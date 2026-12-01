using System;
using System.Diagnostics;
using System.IO;
using System.Text;

internal static class GonixLauncher
{
    private static string QuoteArgument(string value)
    {
        if (value.Length > 0 && value.IndexOfAny(new[] { ' ', '\t', '\n', '\v', '"' }) < 0)
        {
            return value;
        }

        var result = new StringBuilder();
        result.Append('"');
        var backslashes = 0;
        foreach (var character in value)
        {
            if (character == '\\')
            {
                backslashes++;
            }
            else if (character == '"')
            {
                result.Append('\\', backslashes * 2 + 1);
                result.Append('"');
                backslashes = 0;
            }
            else
            {
                result.Append('\\', backslashes);
                backslashes = 0;
                result.Append(character);
            }
        }

        result.Append('\\', backslashes * 2);
        result.Append('"');
        return result.ToString();
    }

    private static int Main(string[] args)
    {
        var root = AppDomain.CurrentDomain.BaseDirectory;
        var script = Path.Combine(root, "Gonix.ps1");
        if (!File.Exists(script))
        {
            Console.Error.WriteLine("No se encontro Gonix.ps1 junto al lanzador.");
            return 1;
        }

        var systemDirectory = Environment.GetFolderPath(Environment.SpecialFolder.System);
        if (Environment.Is64BitOperatingSystem && !Environment.Is64BitProcess)
        {
            systemDirectory = Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.Windows),
                "Sysnative");
        }
        var powershell = Path.Combine(
            systemDirectory,
            @"WindowsPowerShell\v1.0\powershell.exe");
        if (!File.Exists(powershell))
        {
            Console.Error.WriteLine("No se encontro Windows PowerShell 5.1.");
            return 1;
        }

        var arguments = new StringBuilder();
        arguments.Append("-NoProfile -ExecutionPolicy Bypass -File ");
        arguments.Append(QuoteArgument(script));
        foreach (var argument in args)
        {
            arguments.Append(' ');
            arguments.Append(QuoteArgument(argument));
        }

        var startInfo = new ProcessStartInfo
        {
            FileName = powershell,
            Arguments = arguments.ToString(),
            WorkingDirectory = root,
            UseShellExecute = false,
            CreateNoWindow = false
        };

        try
        {
            using (var process = Process.Start(startInfo))
            {
                if (process == null)
                {
                    Console.Error.WriteLine("No se pudo iniciar Windows PowerShell 5.1.");
                    return 1;
                }
                process.WaitForExit();
                return process.ExitCode;
            }
        }
        catch (Exception exception)
        {
            Console.Error.WriteLine("No se pudo iniciar Gonix: " + exception.Message);
            return 1;
        }
    }
}
