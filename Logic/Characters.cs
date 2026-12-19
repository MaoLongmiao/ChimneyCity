using System;
using System.Linq;
using System.Collections.Generic;

namespace ChimneyCity {
    static partial class Rules {
        // Slot, reach, die, flat bonus, capacity, accuracy, armour, movement.
        internal static readonly Dictionary<string,double[]> equipment = new Dictionary<string,double[]> {
            {"铆钉手枪",new double[]{0,8,8,5,6,0,0,0}},
            {"旧式转轮枪",new double[]{0,8,8,5,6,0,0,0}},
            {"短管气步枪",new double[]{0,9,10,4,4,1,0,0}},
            {"双管霰弹枪",new double[]{0,4,12,9,2,0,0,0}},
            {"长管步枪",new double[]{0,10,10,6,6,1,0,0}},
            {"军用步枪",new double[]{0,10,10,6,6,1,0,0}},
            {"链锯剑",new double[]{1,1.5,10,7,0,0,0,0}},
            {"折刃短刀",new double[]{1,1.5,6,7,0,0,0,0}},
            {"气压扳手",new double[]{1,1.5,8,7,0,0,0,0}},
            {"黄铜短杖",new double[]{1,1.5,6,5,0,0,0,0}},
            {"圣堂重锤",new double[]{1,1.5,10,8,0,0,0,0}},
            {"铁头手杖",new double[]{1,1.5,6,6,0,0,0,0}},
            {"防身匕首",new double[]{1,1.5,6,5,0,0,0,0}},
            {"灰林猎刀",new double[]{1,1.5,8,6,0,0,0,0}},
            {"铆钉斧",new double[]{1,1.5,8,8,0,0,0,0}},
            {"锅炉重锤",new double[]{1,1.5,12,8,0,-1,0,0}},
            {"旧皮外套",new double[]{2,0,0,0,0,0,0,0}},
            {"铆接胸甲",new double[]{2,0,0,0,0,0,3,-1}},
            {"衬钢背心",new double[]{2,0,0,0,0,0,1,0}},
            {"黄铜瞄镜",new double[]{3,0,0,0,0,1,0,0}},
            {"发条足环",new double[]{3,0,0,0,0,0,0,1}},
            {"-",new double[]{3,0,0,0,0,0,0,0}}
        };
        static readonly int[] Health={36,28,30,24,38,28,24,30};
        internal static readonly int[] Armour={15,14,14,12,17,13,12,14};
        internal static readonly int[][] Classes={
            new[]{0,1,2},new[]{3,4,0,1,5},new[]{5,6,1,0,2},
            new[]{6,1,0},new[]{3,2,1,4},new[]{7,0,6}
        };
        static readonly string[] Melee={"链锯剑","折刃短刀","气压扳手","黄铜短杖","圣堂重锤","铁头手杖","防身匕首","灰林猎刀"};
        internal static string Recruit(string[] a) {
            int job=I(a,2),hp=0;
            string gun=a[3];
            switch(a[1]){
                case "主角": hp=Health[job]; break;
                case "奥托": job=2; hp=30; gun="铆钉手枪"; break;
                case "格雷戈": job=0; hp=40; gun="军用步枪"; break;
                case "小芬恩": job=1; hp=24; gun="旧式转轮枪"; break;
                default: throw new ArgumentException("unknown party member");
            }
            return String.Join(" ",job,hp,gun,Melee[job],equipment[gun][4]);
        }
        static string Catalog(){
            return string.Join(";",equipment.Select(k=>k.Key+","+string.Join(",",k.Value)));
        }
        static string Stats(string[] a){
            int job=I(a,1);
            var stats=new int[]{Health[job],Armour[job],5,0};
            for(int i=2;i<a.Length;i++){
                var gear=equipment[a[i]];
                stats[1]+=(int)gear[6]; stats[2]+=(int)gear[7]; stats[3]+=(int)gear[5];
            }
            return Pack(stats);
        }
        internal static string Swap(string[] a){
            int slot=I(a,1);
            string old=a[2],next=a[3];
            if(slot<0||slot>3||next==old) return "no";
            if(next=="-"){
                if(slot<2) return "no";
            } else if(I(a,4)<1 || !equipment.ContainsKey(next) || equipment[next][0]!=slot) return "no";
            if(slot!=0) return "yes";
            int cap=(int)equipment[next][4];
            int rounds=I(a,5);
            return Pack(new[]{rounds<0?cap:Math.Min(cap,rounds), I(a,6)});
        }
        static string Maneuver(string[] a){
            // Return remaining action and bonus action, move, magazine, jam, guard, aim.
            int kind=I(a,1),normal=I(a,2),quick=I(a,3),steps=I(a,4),ammo=I(a,5),
                capacity=I(a,6),jam=I(a,7),defense=I(a,8),focus=I(a,9);
            string[] moves={"sprint","guard","aim","reload"};
            if(kind<0 || kind>=moves.Length) return "-";
            string move=moves[kind];
            if(!TurnResources.CanUse(move,normal!=0,quick!=0)) return "-";
            if(TurnResources.For(move)==Cost.Action) normal=0;
            if(TurnResources.For(move)==Cost.Bonus) quick=0;
            switch(kind){
                case 0: steps+=5; break;
                case 1: defense=1; break;
                case 2: focus=1; break;
                case 3:
                    if(ammo==capacity && jam==0) return "-";
                    ammo=capacity; jam=0; break;
                default: return "-";
            }
            return Pack(new[]{normal,quick,steps,ammo,jam,defense,focus});
        }
        static string Heal(string[] a){
            int[] hp=ListOf(a[1]), cap=ListOf(a[2]);
            int i=I(a,3);
            if(i<0){
                i=0;
                for(int k=1;k<hp.Length;k++)
                    if(hp[k]*cap[i]<hp[i]*cap[k]) i=k;
            }
            int result=Math.Min(cap[i],Math.Max(0,hp[i])+15);
            return Pack(new[]{i,result,result-hp[i]});
        }
    }
}
