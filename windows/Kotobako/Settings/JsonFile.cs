using System.IO;
using System.Text;
using Kotobako.Server;

namespace Kotobako.Settings;

internal sealed class JsonFile<T>(string path) where T : class
{
    public T? Load()
    {
        if (!File.Exists(path)) return null;
        var saved = Json.Read<T>(File.ReadAllText(path));
        if (saved == null) File.Copy(path, path + SETTINGS_FILES.DAMAGED_SUFFIX, overwrite: true);
        return saved;
    }

    public void Save(T value)
    {
        Directory.CreateDirectory(Path.GetDirectoryName(path)!);
        var unfinished = path + SETTINGS_FILES.UNFINISHED_SUFFIX;
        using (var file = new FileStream(unfinished, FileMode.Create))
        {
            var data = Encoding.UTF8.GetBytes(Json.Write(value));
            file.Write(data, 0, data.Length);
            file.Flush(flushToDisk: true);
        }
        if (File.Exists(path)) File.Replace(unfinished, path, null);
        else File.Move(unfinished, path);
    }
}
