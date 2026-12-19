using System;
using System.Globalization;
namespace ChimneyCity {
    static partial class Rules {
        internal static string Execute(string line) {
            var previous=CultureInfo.CurrentCulture;
            try {
                CultureInfo.CurrentCulture=CultureInfo.InvariantCulture;
                return Run(line.Split(' '));
            } finally { CultureInfo.CurrentCulture=previous; }
        }
        static string Run(string[] a) {
            switch(a[0]) {
                case "costs": return TurnResources.Catalog();
                case "movement": return TurnResources.Movement(I(a,1),I(a,2),I(a,3)).ToString();
                case "hello": return "RIVET/1";
                case "recruit": return Recruit(a);
                case "stats": return Stats(a);
                case "catalog": return Catalog();
                case "classes": return string.Join(";",Array.ConvertAll(Classes,v=>Pack(v)));
                case "maneuver": return Maneuver(a);
                case "heal": return Heal(a);
                case "swap": return Swap(a);
                case "board": return Configure(a);
                case "move": return Flood(a);
                case "sight": return InSight(I(a,1),I(a,2),double.Parse(a[3]))?"1":"0";
                case "ai": return Plan(a);
                case "formation": return Deploy(a);
                case "strike": return Strike(a);
                case "defend": return Defend(a);
                case "roll": return Dice(I(a,1)).ToString();
                case "check": return Check(a);
                case "sneak": return Watch(a);
                case "turn": return Turn(a);
                case "loot": return Transfer(a);
                case "plot": return Plot(a);
                case "guards": return Guards(a);
            }
            return "ERROR unknown command";
        }
    }
}
