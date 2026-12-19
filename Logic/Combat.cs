using System;
using System.Linq;
namespace ChimneyCity {
    static partial class Rules {
        static readonly Random random=new Random();
        static int Dice(int sides){return random.Next(1,sides+1);}
        static string Check(string[] a){
            int roll=Dice(20);
            return Pack(new[]{roll,roll+I(a,1)>=I(a,2)?1:0});
        }
        // The last two values allow replaying exact dice in regression scenarios.
        static string Strike(string[] a){
            bool skill=I(a,1)>0, magic=I(a,2)>0, gun=I(a,3)>0;
            int bonus=7+(I(a,4)>0?2:0)+(skill?3:0)+(magic?0:I(a,5));
            if(gun) bonus+=I(a,6)+(I(a,7)>0?3:0);
            int armor=I(a,8)>0?15:12;
            int roll=I(a,11)>0?I(a,11):Dice(20);
            bool jam=gun&&roll==1;
            bool hit=!jam&&(magic||roll+bonus>=armor);
            int damage=0;
            if(hit){
                damage=(I(a,12)>0?I(a,12):Dice(magic?8:I(a,9)))+(magic?5:I(a,10))+(skill?5:0);
                if(roll==20) damage*=2;
                if(gun&&armor==15) damage=Math.Max(2,damage-5);
            }
            return Pack(new[]{roll,bonus,armor,hit?1:0,damage,jam?1:0});
        }
        static string Defend(string[] a){
            int ac=I(a,1)+(I(a,2)!=0?3:0);
            if(cover.Any(x=>Distance(x,I(a,3))<1.2)) ac+=2;
            int roll=I(a,5)>0?I(a,5):Dice(20);
            int damage=roll+4<ac?0:(I(a,6)>0?I(a,6):Dice(5))+(I(a,4)>0?4:1);
            return Pack(new[]{ac,roll,damage});
        }
        static string Turn(string[] a){
            int[] hp=ListOf(a[1]);
            for(int i=I(a,2)+1;i<hp.Length;i++) if(hp[i]>0) return i.ToString();
            return "-1";
        }
        static string Transfer(string[] a){
            int src=I(a,1),dst=I(a,2),take=I(a,3);
            if(src<0||dst<0||take<1||take>src) return Pack(new[]{src,dst});
            return Pack(new[]{src-take,checked(dst+take)});
        }
        static string Guards(string[] a){
            var ids=new System.Collections.Generic.List<string>{"captain","dog1","heavy1"};
            if(a[1]!="redirect") ids.Add("dog2");
            if(a[2]!="shortcut") ids.Add("heavy2");
            if(a[3]=="fight" && a[1]!="redirect" && a[1]!="boom") ids.AddRange(new[]{"rein1","rein2"});
            return string.Join(",",ids);
        }
    }
}
