using System;
using System.Collections.Generic;
using System.Linq;

namespace ChimneyCity {
    public enum Cost { Free, Action, Bonus }
    public static class TurnResources {
        private static readonly Dictionary<string,Cost> Costs = new Dictionary<string,Cost>{
            {"attack",Cost.Action}, {"skill",Cost.Action}, {"sprint",Cost.Action},
            {"guard",Cost.Action}, {"explode",Cost.Action}, {"aim",Cost.Bonus},
            {"reload",Cost.Bonus}, {"serum",Cost.Bonus}, {"equip",Cost.Bonus},
            {"inspect",Cost.Free}
        };
        public static Cost For(string id) { return Costs[id]; }
        public static string Catalog() {
            return String.Join(";", Costs.Select(p=>p.Key+","+p.Value.ToString()));
        }
        public static bool CanUse(string id, bool action, bool bonus) {
            switch(For(id)) {
                case Cost.Action: return action;
                case Cost.Bonus: return bonus;
                default: return true;
            }
        }
        public static int Movement(int equipmentBonus, int wear, int roll) {
            return wear<30 && roll<6 ? 2 : Math.Max(0,5+equipmentBonus);
        }
    }
}
