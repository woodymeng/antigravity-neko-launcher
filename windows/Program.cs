using System;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Text.Json;
using System.Windows;

namespace NekoBoot;

internal sealed class Settings
{
    public bool SoundEnabled { get; set; }
    public double Volume { get; set; } = 0.72;
    public double MaxHandoffWaitSec { get; set; } = 2.5;
    public double HandoffLeadSec { get; set; } = 0.55;
    public string? AntigravityPath { get; set; }
    public string? CustomVideoPath { get; set; }
    public string[]? ExtraArgs { get; set; }

    internal static string Local => Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
    internal static string Data => Path.Combine(Local, "AntigravityNekoBoot");
    internal static string Asset(string path) => Path.Combine(AppContext.BaseDirectory, path);
    internal static string? Expand(string? path) => string.IsNullOrWhiteSpace(path)
        ? null : Path.GetFullPath(Environment.ExpandEnvironmentVariables(path), AppContext.BaseDirectory);

    internal static Settings Load(string[] args)
    {
        var path = Path.Combine(Data, "config.json");
        var cfg = new Settings();
        if (File.Exists(path))
        {
            try
            {
                cfg = JsonSerializer.Deserialize<Settings>(File.ReadAllText(path),
                    new JsonSerializerOptions { PropertyNameCaseInsensitive = true }) ?? cfg;
            }
            catch (JsonException ex) { throw new InvalidDataException($"{path}\n{ex.Message}"); }
        }
        if (args.Contains("--sound")) cfg.SoundEnabled = true;
        if (args.Contains("--mute")) cfg.SoundEnabled = false;
        int i = Array.IndexOf(args, "--video");
        if (i >= 0 && i + 1 < args.Length) cfg.CustomVideoPath = args[i + 1];
        cfg.Volume = Math.Clamp(cfg.Volume, 0, 1);
        cfg.MaxHandoffWaitSec = Math.Clamp(cfg.MaxHandoffWaitSec, 0, 10);
        cfg.HandoffLeadSec = Math.Clamp(cfg.HandoffLeadSec, 0, 2);
        return cfg;
    }

    internal string Launch()
    {
        string exe = Expand(AntigravityPath) ?? new[] { Path.Combine(Local, "Programs"),
            Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles),
            Environment.GetFolderPath(Environment.SpecialFolder.ProgramFilesX86) }
            .Select(root => Path.Combine(root, "Antigravity", "Antigravity.exe"))
            .FirstOrDefault(File.Exists) ?? "";
        if (!File.Exists(exe) || !Path.GetFileName(exe).Equals("Antigravity.exe", StringComparison.OrdinalIgnoreCase))
            throw new FileNotFoundException($"Set antigravityPath to the full path of Antigravity.exe in {Data}\\config.json");
        var start = new ProcessStartInfo(exe) { UseShellExecute = false, WorkingDirectory = Path.GetDirectoryName(exe)! };
        start.ArgumentList.Add("--remote-debugging-port=0");
        foreach (string arg in ExtraArgs ?? []) start.ArgumentList.Add(arg);
        using var process = Process.Start(start) ?? throw new InvalidOperationException("Could not start Antigravity.");
        return exe;
    }
}

internal static class Program
{
    [STAThread]
    static int Main(string[] args)
    {
        bool smoke = args.Contains("--smoke-test");
        try
        {
            var cfg = smoke ? new Settings() : Settings.Load(args);
            string? target = smoke || args.Contains("--preview") ? null : cfg.Launch();
            var app = new Application();
            return app.Run(new Splash(cfg, target, smoke));
        }
        catch (Exception ex)
        {
            if (smoke) Console.Error.WriteLine(ex);
            else MessageBox.Show(ex.Message, "Antigravity Neko Boot", MessageBoxButton.OK, MessageBoxImage.Error);
            return 1;
        }
    }
}
