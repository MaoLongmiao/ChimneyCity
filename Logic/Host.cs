using System;
using System.Text;
using System.Globalization;
namespace ChimneyCity {
    // Local command host for the standard Godot build.
    static partial class Rules {
        static void Main() {
            CultureInfo.DefaultThreadCurrentCulture = CultureInfo.InvariantCulture;
            Console.InputEncoding = new UTF8Encoding(false);
            Console.OutputEncoding = new UTF8Encoding(false);
            string line;
            while ((line=Console.ReadLine())!=null) {
                if (line=="quit") return;
                try { Console.WriteLine(Run(line.Split(' '))); }
                catch(Exception e) { Console.WriteLine("ERROR "+e.Message); }
                Console.Out.Flush();
            }
        }
    }
}
