using System;
using System.Web.Script.Serialization;

class Fake {
    static int Main(string[] args) {
        if (args.Length == 2 && args[0] == "request") {
            switch (args[1]) {
                case "invalid": Console.Write("invalid"); return 0;
                case "empty": Console.Write("[]"); return 0;
                case "single": Console.Write("[1]"); return 0;
                case "fail": Console.Error.Write("failure" + new string('x', 65536)); return 7;
            }
        }
        Console.OutputEncoding = new System.Text.UTF8Encoding(false);
        Console.Write(new JavaScriptSerializer().Serialize(new {
            environment = Environment.GetEnvironmentVariable("IPTO_NETWORK_ENV"),
            arguments = args
        }));
        return 0;
    }
}
