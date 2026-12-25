using System;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

// Report one transition per visible app lifetime. Minimized windows still count.
// Short window replacements during updates or opening another project are coalesced.
sealed class LaunchGate {
    bool ready, present;
    long absentAt = -1;
    public bool Sample(bool open, long now) {
        if (!ready) { ready = true; present = open; return false; }
        if (open) {
            absentAt = -1;
            if (present) return false;
            present = true;
            return true;
        }
        if (absentAt < 0) absentAt = now;
        if (now-absentAt >= 1000) present = false;
        return false;
    }
}

static class Watch {
    const string Session = @"Local\CodexWelcome.Desktop.v7";
    delegate bool WindowProc(IntPtr h, IntPtr l);
    [StructLayout(LayoutKind.Sequential)]
    struct Rect { public int left, top, right, bottom; }
    [DllImport("user32.dll")] static extern bool EnumWindows(WindowProc cb,IntPtr data);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
    [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h,out Rect r);
    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h,out uint pid);
    [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern int GetClassName(IntPtr h,StringBuilder s,int n);
    [DllImport("kernel32.dll")] static extern IntPtr OpenProcess(uint access,bool inherit,uint pid);
    [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr handle);
    [DllImport("kernel32.dll",CharSet=CharSet.Unicode,ExactSpelling=true)]
    static extern int GetPackageFamilyName(IntPtr process,ref uint count,StringBuilder name);

    static bool Match(IntPtr window) {
        if(window==IntPtr.Zero || !IsWindowVisible(window)) return false;
        var klass = new StringBuilder(72);
        if(GetClassName(window,klass,klass.Capacity)==0 || klass.ToString()!="Chrome_WidgetWin_1")return false;
        Rect r;
        if(!IsIconic(window) && (!GetWindowRect(window,out r) || r.right-r.left<340 || r.bottom-r.top<240))return false;
        uint pid;
        GetWindowThreadProcessId(window,out pid);
        IntPtr handle=OpenProcess(0x1000,false,pid); // PROCESS_QUERY_LIMITED_INFORMATION
        if(handle==IntPtr.Zero)return false;
        try {
            uint size=256;
            var family=new StringBuilder((int)size);
            return GetPackageFamilyName(handle,ref size,family)==0 &&
                family.ToString().Equals("OpenAI.Codex_2p2nqsd0c76g0",StringComparison.OrdinalIgnoreCase);
        } finally { CloseHandle(handle); }
    }
    static IntPtr Find() {
        IntPtr win=GetForegroundWindow();
        if(Match(win))return win;
        win=IntPtr.Zero;
        EnumWindows(delegate(IntPtr h,IntPtr l) {
            if(!Match(h))return true;
            win=h;return false;
        },IntPtr.Zero);
        return win;
    }
    static int SelfTest() {
        var gate=new LaunchGate();
        bool ok=!gate.Sample(true,0) && !gate.Sample(true,200) && !gate.Sample(false,400) &&
            !gate.Sample(true,800) && !gate.Sample(false,1200) && !gate.Sample(false,2300) &&
            gate.Sample(true,2600) && !gate.Sample(true,2800);
        gate=new LaunchGate();
        return ok && !gate.Sample(false,0) && gate.Sample(true,250) ? 0 : 1;
    }
    static int Main(string[] args) {
        if(args.Length!=1)return 2;
        if(args[0]=="--probe")return Find()==IntPtr.Zero ? 1 : 0;
        if(args[0]=="--self-test")return SelfTest();
        if(args[0]=="--stop" || args[0]=="--status"){
            EventWaitHandle signal;
            if(!EventWaitHandle.TryOpenExisting(Session+".Stop",out signal))return 1;
            using(signal){ if(args[0]=="--stop")signal.Set(); }
            return 0;
        }
        if(args[0]!="--watch")return 2;
        string player=Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"Hello.exe");
        if(!File.Exists(player))return 3;
        bool first;
        using(var instance=new Mutex(true,Session,out first)){
            if(!first)return 0;
            using(var stop=new EventWaitHandle(false,EventResetMode.ManualReset,Session+".Stop")){
                var time=Stopwatch.StartNew();
                var gate=new LaunchGate();
                IntPtr current=IntPtr.Zero;
                bool pending=false;
                do {
                    // Ignore background launches until the main window actually comes forward.
                    if(!Match(current) || pending)current=Find();
                    if(gate.Sample(current!=IntPtr.Zero,time.ElapsedMilliseconds))pending=true;
                    if(current==IntPtr.Zero)pending=false;
                    if(pending && current==GetForegroundWindow() && !IsIconic(current)){
                        pending=false;
                        try {
                            using(var proc=Process.Start(new ProcessStartInfo(player,"--preview --window "+current.ToInt64()){
                                UseShellExecute=false,WorkingDirectory=Path.GetDirectoryName(player)
                            })){}
                        }catch(System.ComponentModel.Win32Exception){}
                    }
                } while(!stop.WaitOne(current==IntPtr.Zero || pending ? 200 : 400));
            }
        }
        return 0;
    }
}
