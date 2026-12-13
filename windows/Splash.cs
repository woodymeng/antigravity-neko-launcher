using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.Wpf;
using System;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Text.Json;
using System.Windows;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Media.Animation;
using System.Windows.Threading;

namespace NekoBoot;

internal sealed class Splash : Window
{
    private readonly WebView2CompositionControl view = new();
    private readonly Settings config;
    private readonly string? executable;
    private readonly bool smoke;
    private readonly DispatcherTimer deadline = new() { Interval = TimeSpan.FromSeconds(15) };
    private readonly DispatcherTimer poll = new() { Interval = TimeSpan.FromMilliseconds(100) };
    private readonly Stopwatch waiting = new();
    private bool closing, played;

    internal Splash(Settings cfg, string? target, bool test)
    {
        config = cfg;
        executable = target;
        smoke = test;
        WindowStyle = WindowStyle.None;
        ResizeMode = ResizeMode.NoResize;
        AllowsTransparency = true;
        Background = Brushes.Transparent;
        Topmost = true;
        ShowInTaskbar = false;
        WindowStartupLocation = WindowStartupLocation.CenterScreen;
        Width = Math.Min(960, Math.Min(SystemParameters.WorkArea.Width, SystemParameters.WorkArea.Height * 16 / 9) * .94);
        Height = Width * 9 / 16;
        Content = view;
        Opacity = 0.01;
        view.DefaultBackgroundColor = System.Drawing.Color.FromArgb(255, 8, 10, 26);
        view.AllowExternalDrop = false;
        view.SizeChanged += (_, e) => view.Clip = new RectangleGeometry(new Rect(e.NewSize), 22, 22);
        PreviewMouseDown += (_, _) => Skip();
        PreviewKeyDown += (_, e) => { if (e.Key is Key.Escape or Key.Space or Key.Enter) Skip(); };
        deadline.Tick += (_, _) => Exit(2);
        poll.Tick += (_, _) => TryHandoff();
        Loaded += LoadStage;
        Closed += (_, _) => { closing = true; deadline.Stop(); poll.Stop(); view.Dispose(); };
    }

    private void Trace(string message)
    {
        if (smoke) Console.Error.WriteLine($"{DateTime.UtcNow:HH:mm:ss.fff} {message}");
    }

    private async void LoadStage(object sender, RoutedEventArgs e)
    {
        deadline.Start();
        Trace("Window loaded");
        try
        {
            string page = new Uri(Settings.Asset("splash/index.html")).AbsoluteUri;
            string script = File.ReadAllText(Settings.Asset("player.js"));
            var options = new CoreWebView2EnvironmentOptions("--autoplay-policy=no-user-gesture-required");
            var env = await CoreWebView2Environment.CreateAsync(null, Path.Combine(Settings.Data, "WebView2"), options);
            if (closing) return;
            Trace("WebView2 " + env.BrowserVersionString);
            await view.EnsureCoreWebView2Async(env);
            if (closing) return;
            Trace("Composition control initialized");
            var web = view.CoreWebView2;
            web.ProcessFailed += (_, e) => Trace("Browser process failed " + e.ProcessFailedKind);
            web.Settings.AreDefaultContextMenusEnabled = false;
            web.Settings.AreDevToolsEnabled = false;
            web.Settings.IsZoomControlEnabled = false;
            web.Settings.AreBrowserAcceleratorKeysEnabled = false;
            web.Settings.AreHostObjectsAllowed = false;
            web.NavigationStarting += (_, args) => args.Cancel = args.Uri != page;
            web.NewWindowRequested += (_, args) => args.Handled = true;
            web.WebMessageReceived += (_, args) =>
            {
                Trace($"Message {args.WebMessageAsJson}, same source {args.Source == page}");
                if (closing || args.Source != page || !args.WebMessageAsJson.StartsWith('"')) return;
                switch (args.TryGetWebMessageAsString())
                {
                    case "skip": Skip(); break;
                    case "played": played = true; break;
                    case "handoff-ready":
                        if (waiting.IsRunning) break;
                        waiting.Start();
                        TryHandoff();
                        break;
                }
            };
            web.NavigationCompleted += async (_, nav) =>
            {
                if (closing) return;
                try
                {
                    Trace("Navigation " + nav.WebErrorStatus);
                    if (!nav.IsSuccess) throw new IOException($"Splash navigation failed ({nav.WebErrorStatus}).");
                    string? custom = Settings.Expand(config.CustomVideoPath);
                    string movie = File.Exists(custom) ? custom : Settings.Asset("videos/trio.mp4");
                    string? cue = new[] { "wav", "mp3", "m4a" }.Select(ext => Settings.Asset($"audio/jiqi.{ext}")).FirstOrDefault(File.Exists);
                    var json = JsonSerializer.Serialize(new {
                        smoke, soundEnabled = config.SoundEnabled, volume = config.Volume,
                        handoffLeadSec = config.HandoffLeadSec,
                        video = new Uri(movie).AbsoluteUri, voice = cue == null ? null : new Uri(cue).AbsoluteUri
                    });
                    view.Focus();
                    var result = await web.ExecuteScriptAsync($"{script}\nplayWindowsSequence({json}); true;");
                    if (result != "true") throw new InvalidDataException("Cannot initialize the splash player.");
                    Trace("Player ready");
                    if (!closing) FadeIn();
                }
                catch (Exception error) { Fail(error); }
            };
            web.Navigate(page);
        }
        catch (Exception error) { Fail(error); }
    }

    private void FadeIn()
    {
        BeginAnimation(OpacityProperty, new DoubleAnimation(0, 1, TimeSpan.FromMilliseconds(260)));
    }

    private void TryHandoff()
    {
        if (closing) return;
        Workspace? target = executable == null ? null : Workspace.Find(executable);
        if (target == null && executable != null && waiting.Elapsed.TotalSeconds < config.MaxHandoffWaitSec)
        {
            poll.Start();
            return;
        }
        poll.Stop();
        _ = view.CoreWebView2.ExecuteScriptAsync(target == null ? "window.__triggerHandoff(false)" : "window.__triggerHandoff(true)");
        Dissolve(target, 400);
    }

    private void Skip()
    {
        if (!closing) Dissolve(executable == null ? null : Workspace.Find(executable), 120);
    }

    private void Dissolve(Workspace? target, int ms)
    {
        Trace("Dissolving");
        closing = true;
        poll.Stop();
        var duration = TimeSpan.FromMilliseconds(ms);
        var ease = new CubicEase { EasingMode = EasingMode.EaseOut };
        if (target != null && ms == 400)
        {
            // Convert physical screen coordinates to offsets in the splash's DPI.
            var top = PointFromScreen(target.Bounds.TopLeft);
            var bottom = PointFromScreen(target.Bounds.BottomRight);
            void Move(DependencyProperty prop, double start, double delta) {
                if (!double.IsFinite(start)) return;
                BeginAnimation(prop, new DoubleAnimation(start, start + .42 * delta, duration) { EasingFunction = ease });
            }
            Move(LeftProperty, Left, top.X);
            Move(TopProperty, Top, top.Y);
            Move(WidthProperty, Width, bottom.X - top.X - Width);
            Move(HeightProperty, Height, bottom.Y - top.Y - Height);
        }
        var fade = new DoubleAnimation(Opacity, 0, duration) { EasingFunction = ease };
        // A disconnected desktop may suspend WPF rendering. Finish on wall time too.
        var timeout = new DispatcherTimer { Interval = TimeSpan.FromMilliseconds(ms + 150) };
        void Complete(object? sender, EventArgs e) {
            if (!timeout.IsEnabled) return;
            timeout.Stop();
            if (target != null) Workspace.SetForegroundWindow(target.Handle);
            Exit(smoke && !played ? 3 : 0);
        }
        timeout.Tick += Complete;
        fade.Completed += Complete;
        timeout.Start();
        BeginAnimation(OpacityProperty, fade);
    }

    private void Fail(Exception error)
    {
        if (closing) return;
        closing = true;
        deadline.Stop();
        Dispatcher.BeginInvoke(() => {
            if (smoke) Console.Error.WriteLine(error);
            else MessageBox.Show($"Check Microsoft Edge WebView2 Runtime.\n{error.Message}", "Antigravity Neko Boot");
            Exit(1);
        });
    }

    private void Exit(int code) => Application.Current.Shutdown(code);
}
