package
{
   public class AlienSettings
   {
      
      public var wavePower:Number = 0.07;
      
      public var waveFrequ:Number = 0.1;
      
      public var range:int = 80;
      
      public var damage:int = 1;
      
      public var delay:int = 180;
      
      public var speed:Number = 0.2;
      
      public var attackSpeed:Number = 0.4;
      
      public var isCamicadze:Boolean;
      
      public var isShoot:Boolean;
      
      public var HP:int;
      
      public var attackPoint:int;
      
      public var size:int;
      
      public function AlienSettings()
      {
         super();
      }
      
      public function init(param1:int, param2:int, param3:int) : void
      {
         var _loc4_:Number = Math.max(1,Math.sqrt(param1) / 2);
         this.size = param1;
         wavePower = 0.05 + Random.rnd() * 0.3;
         waveFrequ = 0.02 + Random.rnd() * 0.2;
         damage = 1;
         speed = 0.05;
         attackSpeed = 0.05;
         var _loc5_:Number = 180;
         isShoot = false;
         isCamicadze = false;
         var _loc7_:Number = 1.2 + param2 / 40;
         HP = param3 * Math.max(1,param1 / 2);
         if(param1 > 1 && (Random.g() & 1) != 0)
         {
            range = 80;
            isShoot = true;
         }
         else
         {
            range = 50;
         }
         if(param1 == 1)
         {
            isCamicadze = (Random.g() & 1) == 0;
         }
         else if(param1 == 64)
         {
            range += 30;
            damage += 6 + param2 / 4;
         }
         var _loc6_:int = param2 / 5 + Math.sqrt(param1);
         while(_loc6_ > 0)
         {
            switch(Random.g() % 5)
            {
               case 0:
                  damage = damage + 1;
                  break;
               case 1:
                  if(range < 250)
                  {
                     range += 10;
                  }
                  else
                  {
                     _loc6_++;
                  }
                  break;
               case 2:
                  speed += 0.02;
                  break;
               case 3:
                  _loc5_ *= 0.95;
                  break;
               default:
                  attackSpeed += 0.1;
            }
            _loc6_--;
         }
         if(isCamicadze)
         {
            damage *= 2;
         }
         delay = _loc5_;
         attackSpeed += speed;
         speed /= _loc4_;
         attackSpeed /= _loc4_;
         speed = Math.max(0.02,speed);
         attackSpeed = Math.max(0.04,attackSpeed);
         waveFrequ /= _loc4_;
      }
      
      public function multiply(param1:int) : void
      {
         damage *= param1;
         HP *= param1;
      }
   }
}

