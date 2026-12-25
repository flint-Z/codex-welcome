using System;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Threading;

// Windows packaged application launcher. No process injection, keyboard hooks or background services.
[ComImport,Guid("45BA127D-10A8-46EA-8AB7-56EA9078943C")]
class ActivationManager {}
[ComImport,Guid("2E941141-7F97-4756-BA1D-9DECDE894A3D"),InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IActivationManager {
    [PreserveSig] int ActivateApplication([MarshalAs(UnmanagedType.LPWStr)] string app,[MarshalAs(UnmanagedType.LPWStr)] string args,uint flags,out uint pid);
}
sealed class Hello : Window {
    const string AppId = "OpenAI.Codex_2p2nqsd0c76g0!App";
    readonly string home=AppDomain.CurrentDomain.BaseDirectory;
    readonly string prefs=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"FirstCursor","audio.txt");
    readonly Stopwatch elapsed=Stopwatch.StartNew();
    readonly DispatcherTimer timer=new DispatcherTimer(){ Interval=TimeSpan.FromMilliseconds(16) };
    readonly MediaElement player=new MediaElement{LoadedBehavior=MediaState.Manual,UnloadedBehavior=MediaState.Close,Stretch=Stretch.Uniform};
    readonly bool test,launch,mute,skipTest;
    readonly string log;
    bool done,opened,entering,fading;
    volatile bool handoff;
    readonly object gate=new object();
    readonly Image seed=new Image{Stretch=Stretch.Uniform,IsHitTestVisible=false};
    void Still(){
        string path=Path.Combine(home,"Sleep.png");
        if(!File.Exists(path))return;
        var pic=new System.Windows.Media.Imaging.BitmapImage();
        pic.BeginInit();
        pic.CacheOption=System.Windows.Media.Imaging.BitmapCacheOption.OnLoad;
        pic.UriSource=new Uri(path);
        pic.EndInit();
        pic.Freeze();
        seed.Source=pic;
    }
    void Fade(double seconds){
        double u=Math.Max(0,Math.Min(1,(seconds-5.23)/.36));
        Opacity=1-u*u*(3-2*u);
        if(test&&!fading){TraceLine("fade start opacity="+Opacity);fading=true;}
    }
    // Offscreen test samples only this element's rendered pixels, never the user's screen.
    int captures=0;
    void Sample(){
        int width=(int)player.ActualWidth,height=(int)player.ActualHeight;
        var bmp=new System.Windows.Media.Imaging.RenderTargetBitmap(width,height,96,96,PixelFormats.Pbgra32);
        bmp.Render(player);
        byte[] bytes=new byte[width*height*4];
        bmp.CopyPixels(bytes,width*4,0);
        int n=0,peak=0;
        for(int i=0;i<bytes.Length;i+=4){
            peak=Math.Max(peak,bytes[i]);
            if(bytes[i]>90)n++;
        }
        TraceLine("preview "+captures+" peak="+peak+" bright="+n+" opacity="+Opacity.ToString("F2"));
        captures++;
    }
    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h,out uint pid);
    bool returned;
    void KeepControls(){
        if(test||!launch||returned||IsActive||!handoff)return;
        uint pid;GetWindowThreadProcessId(GetForegroundWindow(),out pid);
        try{
            using(var proc=Process.GetProcessById((int)pid)){
                if(proc.ProcessName=="ChatGPT"){returned=Activate();}
            }
        }catch(ArgumentException){} catch(InvalidOperationException){} catch(System.ComponentModel.Win32Exception){}
    }
    double last;
    int result;
    static bool Has(string[] args,string flag){ return Array.IndexOf(args,flag)>=0; }
    void TraceLine(string line) {
        if(!test)return;
        try{ lock(gate) File.AppendAllText(log,elapsed.ElapsedMilliseconds+" "+line+Environment.NewLine,Encoding.UTF8); }catch{}
    }
    bool ReadMuted(){
        try{return File.Exists(prefs)&&File.ReadAllText(prefs).Trim()=="mute";}catch{return false;}
    }
    void SetMuted(bool value){
        player.IsMuted=value;
        if(test)return;
        try{ Directory.CreateDirectory(Path.GetDirectoryName(prefs));File.WriteAllText(prefs,value?"mute":"on"); }catch{}
    }
    public Hello(string[] args) {
        test=Has(args,"--test");
        log=Path.Combine(Path.GetTempPath(),"FirstCursor-"+Process.GetCurrentProcess().Id+".log");
        launch=!Has(args,"--preview")&&(!test||Has(args,"--activate"));
        skipTest=test&&Has(args,"--skip");
        mute=Has(args,"--mute")||test||ReadMuted();
        Title="Codex · 是你呀";
        Background=new SolidColorBrush(Color.FromRgb(3,5,9));
        WindowStyle=WindowStyle.None;AllowsTransparency=true;ResizeMode=ResizeMode.NoResize;ShowInTaskbar=false;
        WindowStartupLocation=WindowStartupLocation.Manual;
        ShowActivated=!test;Topmost=!test;
        Left=test?-24000:0;Top=test?-24000:0;
        Width=test?800:SystemParameters.PrimaryScreenWidth;
        Height=test?450:SystemParameters.PrimaryScreenHeight;
        Cursor=Cursors.None;
        var layers=new Grid();layers.Children.Add(player);layers.Children.Add(seed);Content=layers;player.Volume=0.63;player.IsMuted=mute;
        PreviewKeyDown+=delegate(object s,KeyEventArgs e){
            if(e.Key==Key.Escape||e.Key==Key.Space)Finish("skip",0);
            if(e.Key==Key.M&&!e.IsRepeat)SetMuted(!player.IsMuted);
        };
        PreviewMouseLeftButtonDown+=delegate{Finish("click",0);};
        player.MediaOpened+=delegate{
            opened=true;
            TraceLine("opened "+player.NaturalVideoWidth+"x"+player.NaturalVideoHeight+" muted="+player.IsMuted+" duration="+player.NaturalDuration);
        };
        player.MediaEnded+=delegate{Finish("ended",0);};
        player.MediaFailed+=delegate(object s,ExceptionRoutedEventArgs e){ Finish("failed "+e.ErrorException.Message,2); };
        Closing+=delegate{if(!done){done=true;timer.Stop();player.Close();ActivateHost();}};
        timer.Tick+=delegate{
            double at=player.Position.TotalSeconds;
            if(!test && at<5.00)KeepControls();
            if(at>.042)seed.Visibility=Visibility.Collapsed;
            if(at>=5.23&&(!launch||handoff))Fade(at);
            if(test && captures<6 && at>new double[]{.28,1.62,2.48,3.78,4.95,5.41}[captures])Sample();
            if(at-last>.5){TraceLine("playing "+at.ToString("F3"));last=at;}
            if(skipTest&&at>.39){SetMuted(true);Finish("skip",0);return;}
            if(!opened&&elapsed.ElapsedMilliseconds>5000||elapsed.ElapsedMilliseconds>10400)Finish("timeout",3);
        };
        Loaded+=delegate{
            TraceLine("start");
            string file=Path.Combine(home,"Intro.mp4");
            if(!File.Exists(file)){Finish("missing",4);return;}
            try{
                try{Still();}catch(Exception){seed.Visibility=Visibility.Collapsed;}
                timer.Start();player.Source=new Uri(file);player.Play();
                ActivateHost();
            }
            catch(Exception e){Finish("error "+e.Message,2);}
        };
    }
    void ActivateHost(){
        if(!launch||entering)return;
        entering=true;
        // Only Windows' packaged activation runs on the STA. No app injection or network.
        Thread worker=new Thread(LaunchPackage);
        worker.SetApartmentState(ApartmentState.STA);
        worker.Start();
    }
    void LaunchPackage(){
        TraceLine("activation requested");
        try{
            uint pid;
            IActivationManager a=(IActivationManager)new ActivationManager();
            int hr=a.ActivateApplication(AppId,null,0,out pid);
            TraceLine("activation "+hr+" pid="+pid);
            if(hr>=0){
                handoff=true;
                return;
            }
        }catch(Exception e){TraceLine(e.Message);}
        try{
            Process.Start(new ProcessStartInfo("explorer.exe",@"shell:AppsFolder\"+AppId){UseShellExecute=true});
            handoff=true;TraceLine("shell fallback");
        }catch{result=5;}
    }
    void Finish(string why,int code){
        if(done)return;done=true;timer.Stop();
        TraceLine(why+" opacity="+Opacity.ToString("F3"));if(result!=5)result=code;
        ActivateHost();player.Close();Close();
    }
    [STAThread]
    static int Main(string[] args){
        bool first;
        using(var mutex=new Mutex(true,@"Local\CodexWelcomeFirstCursor"+(Has(args,"--test")?"Test":""),out first)){
            if(!first)return 0;
            var window=new Hello(args);
            var app=new Application();
            app.Run(window);
            return window.result;
        }
    }
}
