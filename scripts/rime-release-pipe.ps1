# rime-release-pipe.ps1 — Windows：把「從輸入法開出來的程式」手上的小狼毫服務管線收回來
#
# 重啟 WeaselServer 之前一定要先跑這支（rime-update.ps1 會呼叫；過渡期由 rime-apply.ps1 代勞）。
# 不這樣做，服務一退出，所有用輸入法的程式都會卡死，只能強制關閉。
#
# ── 為什麼（實機查到的，原委見 docs/GOTCHAS.md「從輸入法開出來的程式會握著服務的管線」）──
#   小狼毫建立具名管線（\\.\pipe\<使用者>\WeaselNamedPipe）時把伺服器端的 handle 設成「可繼承」。
#   舊版從輸入法開東西（lua 的 io.popen／os.execute → cmd → start）每一層都是「繼承 handle」的方式
#   建立行程，所以 '/git、'/setup 的視窗、'/phrase 開的編輯器，手上都有一份服務端的管線。
#   服務退出時，這幾條管線因為還有人握著而不會消失，卻也沒有人服務：
#     ‧ 用輸入法的程式看到管線還在，就不會把服務叫起來，而是一直等著連上去 → 程式沒有回應
#     ‧ 新的服務啟動時會先連「舊服務」叫它退出 → 一樣等在這條上（log 停在第一行）
#   handle 一關，管線就跟著消失，客戶端發現服務不在，會照常把它叫起來。
#   （新版的 lua 改用 ShellExecute 開東西，開出來的程式不再繼承；這支是替舊版開的視窗善後。）
#
# ── 做什麼 ──
#   服務在跑：找出其他行程手上「跟服務的管線同一個物件」的 handle，從那個行程裡關掉。
#             那些程式從來不知道自己有這個 handle（是繼承來的），關掉不影響它們。
#             三個條件都成立才動：
#               1. 服務那邊的 handle 查得出是這條管線 —— 或正忙查不出來（服務的管線平常就是忙的：
#                  有一條執行緒卡在等連線或等下一個按鍵），但不能是「確定不是」
#               2. 兩邊是同一個物件（CompareObjectHandles：只問物件管理員，不碰檔案，不會卡住。
#                  Windows 11 24H2 起一般權限拿不到核心物件位址，不能直接比位址）
#               3. 持有的行程比服務晚啟動（繼承只會從服務往後傳）
#             ⚠ 只看第 2 條不夠：服務自己也可能從父行程繼承到別的東西。草稿版只比「同一個物件」，
#               測試時把編輯器、終端機的標準輸出入一起關掉了，整個工作階段斷線。
#   服務沒在跑、管線卻還在（殭屍）：照名字找出握著它的 handle 關掉。這時沒有人在用那條管線，
#             名字查得出來，比對是精確的。
#   查名字要碰檔案本身，別人正卡在讀寫的同步 handle 會讓查詢跟著卡住，所以全部平行查、共用一個期限。
#
# ⚠ 要能在 Windows PowerShell 5.1 跑（Add-Type 用的是 C# 5 編譯器：不要用 $"" 字串、?. 這類新語法）。
#   本檔存成「UTF-8 含 BOM」。

[CmdletBinding()]
param(
    [int[]]$ServerPid,                       # 服務的 PID（預設＝所有 WeaselServer）；給空陣列＝當作服務沒在跑
    [string]$PipeName = 'WeaselNamedPipe',   # 管線名稱的最後一段（測試用別的名字）
    [int]$TimeoutMs = 400,                   # 查名字的期限（整批共用）
    [switch]$ListOnly,                       # 只列出誰握著，不關
    [switch]$Quiet                           # 不印訊息，只回傳結果
)

$ErrorActionPreference = 'Stop'

if (-not $PSBoundParameters.ContainsKey('ServerPid')) {
    $ServerPid = @(Get-Process WeaselServer -ErrorAction SilentlyContinue | ForEach-Object { $_.Id })
}

if (-not ('NaReleasePipe2' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Threading;

public static class NaReleasePipe2
{
    [StructLayout(LayoutKind.Sequential)]
    struct Entry   // SYSTEM_HANDLE_TABLE_ENTRY_INFO_EX
    {
        public IntPtr Object;
        public IntPtr Pid;
        public IntPtr Handle;
        public uint Access;
        public ushort BackTrace;
        public ushort TypeIndex;
        public uint Attributes;
        public uint Reserved;
    }

    [DllImport("ntdll.dll")] static extern int NtQuerySystemInformation(int cls, IntPtr buf, int len, out int retLen);
    [DllImport("kernel32.dll", SetLastError = true)] static extern IntPtr OpenProcess(uint access, bool inherit, int pid);
    [DllImport("kernel32.dll", SetLastError = true)] static extern bool DuplicateHandle(IntPtr srcProc, IntPtr src, IntPtr dstProc, out IntPtr dst, uint access, bool inherit, uint options);
    [DllImport("kernel32.dll")] static extern IntPtr GetCurrentProcess();
    [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);
    [DllImport("kernelbase.dll")] static extern bool CompareObjectHandles(IntPtr a, IntPtr b);
    [DllImport("kernel32.dll")] static extern bool GetNamedPipeInfo(IntPtr h, out uint flags, IntPtr outSize, IntPtr inSize, IntPtr maxInst);
    [DllImport("kernel32.dll")] static extern bool GetFileInformationByHandleEx(IntPtr h, int cls, IntPtr buf, int size);

    const int SystemExtendedHandleInformation = 64;
    const int STATUS_INFO_LENGTH_MISMATCH = unchecked((int)0xC0000004);
    const uint PROCESS_DUP_HANDLE = 0x40;
    const uint DUPLICATE_CLOSE_SOURCE = 1;
    const uint DUPLICATE_SAME_ACCESS = 2;
    const uint OBJ_INHERIT = 2;
    const uint PIPE_SERVER_END = 1;
    const int FileNameInfo = 2;

    public class Result
    {
        public bool ServerRunning;
        public bool PipeFound;          // 殭屍模式：名字對得上的管線存在
        public int Closed;
        public int Failed;              // 確定是副本、卻關不掉
        public List<string> Holders = new List<string>();
    }

    static List<Entry> Snapshot()
    {
        int len = 1 << 20;
        while (true)
        {
            IntPtr buf = Marshal.AllocHGlobal(len);
            try
            {
                int ret;
                int st = NtQuerySystemInformation(SystemExtendedHandleInformation, buf, len, out ret);
                if (st == STATUS_INFO_LENGTH_MISMATCH) { len = Math.Max(len * 2, ret + (1 << 16)); continue; }
                if (st != 0) throw new Exception("NtQuerySystemInformation failed: 0x" + st.ToString("x8"));
                long n = Marshal.ReadIntPtr(buf).ToInt64();
                int size = Marshal.SizeOf(typeof(Entry));
                long first = buf.ToInt64() + IntPtr.Size * 2;
                var list = new List<Entry>((int)n);
                for (long i = 0; i < n; i++)
                    list.Add((Entry)Marshal.PtrToStructure(new IntPtr(first + i * size), typeof(Entry)));
                return list;
            }
            finally { Marshal.FreeHGlobal(buf); }
        }
    }

    // 可能是管線伺服器端的 handle：檔案物件、可繼承（不可繼承的根本不會跑到子行程去）、可讀可寫
    static bool Candidate(Entry e, int fileType)
    {
        return e.TypeIndex == fileType && (e.Attributes & OBJ_INHERIT) != 0 && (e.Access & 3) == 3;
    }

    // 一批 handle 一起查：1＝名字以 suffix 結尾的管線伺服器端；0＝確定不是；-1＝期限內查不出來
    // 。全部平行查、共用一個期限，卡住的再多也只等一次。
    static int[] QueryServerPipes(List<IntPtr> hs, string suffix, int timeoutMs)
    {
        var res = new int[hs.Count];
        var threads = new List<Thread>();
        for (int i = 0; i < hs.Count; i++)
        {
            res[i] = -1;
            int k = i;
            var t = new Thread(delegate ()
            {
                IntPtr h = hs[k];
                uint flags;
                if (!GetNamedPipeInfo(h, out flags, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero) || (flags & PIPE_SERVER_END) == 0) { res[k] = 0; return; }
                IntPtr buf = Marshal.AllocHGlobal(2048);
                try
                {
                    if (!GetFileInformationByHandleEx(h, FileNameInfo, buf, 2048)) { res[k] = 0; return; }
                    int bytes = Marshal.ReadInt32(buf);
                    string name = Marshal.PtrToStringUni(new IntPtr(buf.ToInt64() + 4), bytes / 2);
                    res[k] = name.EndsWith(suffix, StringComparison.OrdinalIgnoreCase) ? 1 : 0;
                }
                finally { Marshal.FreeHGlobal(buf); }
            }, 65536);
            t.IsBackground = true;
            t.Start();
            threads.Add(t);
        }
        var sw = Stopwatch.StartNew();
        foreach (var t in threads)
        {
            long left = timeoutMs - sw.ElapsedMilliseconds;
            t.Join(left > 0 ? (int)left : 0);
        }
        return (int[])res.Clone();
    }

    static bool PipeExists(string suffix)
    {
        try
        {
            foreach (string p in Directory.GetFiles(@"\\.\pipe\"))
                if (p.EndsWith(suffix, StringComparison.OrdinalIgnoreCase)) return true;
        }
        catch { return true; }   // 列不出來就當作可能有，照樣掃
        return false;
    }

    static DateTime StartTime(int pid)
    {
        try { using (var p = Process.GetProcessById(pid)) return p.StartTime; }
        catch { return DateTime.MinValue; }
    }

    static string Describe(int pid)
    {
        try { using (var p = Process.GetProcessById(pid)) return p.ProcessName + "(" + pid + ")"; }
        catch { return "pid " + pid; }
    }

    public static Result Release(int[] serverPids, string pipeName, int timeoutMs, bool listOnly)
    {
        var r = new Result();
        string suffix = "\\" + pipeName;
        var servers = new HashSet<int>(serverPids);
        r.ServerRunning = servers.Count > 0;
        if (!r.ServerRunning)
        {
            r.PipeFound = PipeExists(suffix);
            if (!r.PipeFound) return r;      // 服務沒在跑、管線也不在：沒有殭屍
        }

        int me = Process.GetCurrentProcess().Id;
        IntPtr self = GetCurrentProcess();
        List<Entry> all;
        int fileType = -1;
        // 檔案物件的型別編號每次開機都可能不同：開一個檔案，看它在表裡的編號
        using (var probe = File.OpenRead(typeof(object).Assembly.Location))
        {
            all = Snapshot();
            long ph = probe.SafeFileHandle.DangerousGetHandle().ToInt64();
            foreach (var e in all)
                if ((int)e.Pid.ToInt64() == me && e.Handle.ToInt64() == ph) { fileType = e.TypeIndex; break; }
        }
        if (fileType < 0) throw new Exception("cannot determine the File object type index");

        var procs = new Dictionary<int, IntPtr>();
        var serverHandles = new List<IntPtr>();
        var holders = new HashSet<int>();
        try
        {
            Func<int, IntPtr> open = delegate (int pid)
            {
                IntPtr hp;
                if (!procs.TryGetValue(pid, out hp))
                {
                    hp = pid == me ? self : OpenProcess(PROCESS_DUP_HANDLE, false, pid);
                    procs[pid] = hp;
                }
                return hp;
            };

            DateTime serverStart = DateTime.MaxValue;
            if (r.ServerRunning)
            {
                var dups = new List<IntPtr>();
                foreach (var e in all)
                {
                    int pid = (int)e.Pid.ToInt64();
                    if (!servers.Contains(pid) || !Candidate(e, fileType)) continue;
                    IntPtr hp = open(pid), d;
                    if (hp != IntPtr.Zero && DuplicateHandle(hp, e.Handle, self, out d, 0, false, DUPLICATE_SAME_ACCESS)) dups.Add(d);
                }
                int[] q = QueryServerPipes(dups, suffix, timeoutMs);
                for (int i = 0; i < dups.Count; i++)
                {
                    if (q[i] == 0) CloseHandle(dups[i]); else serverHandles.Add(dups[i]);
                }
                if (serverHandles.Count == 0) return r;
                foreach (int pid in servers)
                {
                    DateTime t = StartTime(pid);
                    if (t != DateTime.MinValue && t < serverStart) serverStart = t;
                }
            }

            var cands = new List<Entry>();
            var candDups = new List<IntPtr>();
            var started = new Dictionary<int, DateTime>();
            foreach (var e in all)
            {
                int pid = (int)e.Pid.ToInt64();
                if (servers.Contains(pid) || !Candidate(e, fileType)) continue;
                if (r.ServerRunning)
                {
                    DateTime t;
                    if (!started.TryGetValue(pid, out t)) { t = StartTime(pid); started[pid] = t; }
                    if (t == DateTime.MinValue || t < serverStart) continue;
                }
                IntPtr hp = open(pid), d;
                if (hp == IntPtr.Zero) continue;                 // 打不開的行程（系統、其他使用者）不會是從輸入法開的
                if (!DuplicateHandle(hp, e.Handle, self, out d, 0, false, DUPLICATE_SAME_ACCESS)) continue;
                cands.Add(e);
                candDups.Add(d);
            }

            int[] zq = r.ServerRunning ? null : QueryServerPipes(candDups, suffix, timeoutMs);
            for (int i = 0; i < cands.Count; i++)
            {
                Entry e = cands[i];
                IntPtr d = candDups[i];
                int pid = (int)e.Pid.ToInt64();
                bool holder = false;
                if (r.ServerRunning)
                {
                    foreach (IntPtr s in serverHandles)
                        if (CompareObjectHandles(s, d)) { holder = true; break; }
                }
                else
                {
                    holder = zq[i] == 1;
                }
                CloseHandle(d);
                if (!holder) continue;

                holders.Add(pid);
                if (listOnly) continue;
                IntPtr unused;
                bool ok = pid == me
                    ? CloseHandle(e.Handle)
                    : DuplicateHandle(open(pid), e.Handle, IntPtr.Zero, out unused, 0, false, DUPLICATE_CLOSE_SOURCE);
                if (ok) r.Closed++; else r.Failed++;
            }
        }
        finally
        {
            // 自己複製來比對的那幾份一定要關，查詢還卡著的也一樣（系統呼叫進行中，物件由核心自己留著，
            // 關 handle 是安全的）。留著的話，握住管線不放的就變成這支腳本自己。
            foreach (IntPtr s in serverHandles) CloseHandle(s);
            foreach (var kv in procs) if (kv.Key != me && kv.Value != IntPtr.Zero) CloseHandle(kv.Value);
        }
        foreach (int pid in holders) r.Holders.Add(Describe(pid));
        return r;
    }
}
'@
}

$result = [NaReleasePipe2]::Release([int[]]@($ServerPid), $PipeName, $TimeoutMs, [bool]$ListOnly)

if (-not $Quiet -and $result.Holders.Count -gt 0) {
    $who = $result.Holders -join '、'
    if ($ListOnly) {
        Write-Host "      握著輸入法服務管線的程式：$who"
    } else {
        Write-Host "      收回 $($result.Closed) 個從輸入法繼承來的服務管線（$who），重啟服務時才不會卡住其他程式。" -ForegroundColor DarkGray
        if ($result.Failed -gt 0) {
            Write-Host "      ⚠ 有 $($result.Failed) 個收不回來（可能是以系統管理員身分執行的程式）。" -ForegroundColor Yellow
        }
    }
}
return $result
