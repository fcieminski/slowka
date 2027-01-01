using System;
using System.IO;
using System.Runtime.Serialization;
using System.Runtime.Serialization.Json;
using System.Text;
using System.Xml;

namespace Kotobako.Server;

internal static class Json
{
    public static string Write<T>(T value)
    {
        using var stream = new MemoryStream();
        new DataContractJsonSerializer(typeof(T)).WriteObject(stream, value);
        return Encoding.UTF8.GetString(stream.ToArray());
    }

    public static T? Read<T>(string text) where T : class
    {
        using var stream = new MemoryStream(Encoding.UTF8.GetBytes(text));
        try
        {
            return (T?)new DataContractJsonSerializer(typeof(T)).ReadObject(stream);
        }
        catch (Exception error) when (error is SerializationException or XmlException)
        {
            return null;
        }
    }
}
