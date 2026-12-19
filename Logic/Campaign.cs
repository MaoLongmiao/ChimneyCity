using System;
using System.Collections.Generic;

namespace ChimneyCity {
    static partial class Rules {
        // Two relationship deltas, serum, spend coins, clear debt, then clock indices.
        static string Plot(string[] a) {
            var result = new List<int>{0,0,0,0,0};
            switch(a[1]) {
                case "proof": break;
                case "redirect": result.AddRange(new[]{7,7}); break;
                case "boom": result.AddRange(new[]{2,3}); break;
                case "spell": result.Add(6); break;
                case "alarm": result.Add(2); break;
                case "vent":
                case "cut": result.Add(3); break;
                case "leave": result.AddRange(new[]{1,7}); break;
                case "protect":
                    result[0]=1;
                    result[2]=2;
                    result.Add(4);
                    break;
                case "shortcut":
                    result[0]=-3;
                    result[1]=-1;
                    result.Add(7);
                    break;
                case "pay":
                case "fake":
                    if(a[1]=="pay" && I(a,2)==0) result[3]=1;
                    result[4]=1;
                    result.Add(0);
                    break;
                default: throw new ArgumentException("Unknown choice");
            }
            return Pack(result);
        }
    }
}
