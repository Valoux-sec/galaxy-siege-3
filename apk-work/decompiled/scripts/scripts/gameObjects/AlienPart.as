package gameObjects
{
   import engine.MDisplayObject;
   import engine.MSprite;
   
   public class AlienPart extends MSprite
   {
      
      public static var seed:int;
      
      public static var phaseShift:Number;
      
      private static var isAttack:Boolean;
      
      public var phase1:Number = 0;
      
      public var phase2:Number = 0;
      
      public var isLeft:Number = 1;
      
      public var speed1:Number = 0.2;
      
      public var speed2:Number = 0.03;
      
      public var baseAngle:Number = 0;
      
      public function AlienPart()
      {
         super();
      }
      
      override public function constructor() : void
      {
         Random.seed(seed);
         baseAngle = r;
         phase1 = Random.rnd() * 6.283185307179586 + Math.abs(r) * phaseShift;
         phase2 = Random.rnd() * 6.283185307179586 + Math.abs(r) * phaseShift;
         speed1 = Random.rnd() * 0.2;
         speed1 *= speed1;
         speed1 += 0.02;
         speed2 = Random.rnd() * 0.4;
         speed2 *= speed2;
         speed2 += 0.05;
         if((Random.g() & 1) == 0)
         {
            isLeft = scaleY;
         }
         else
         {
            isLeft = 1;
         }
      }
      
      public function reflect() : void
      {
         var _loc1_:AlienPart = null;
         y = -y;
         scaleY = -scaleY;
         midY = -midY;
         r = -r;
         for each(var _loc2_:MDisplayObject in childrens)
         {
            _loc1_ = _loc2_ as AlienPart;
            if(_loc1_)
            {
               _loc1_.reflect();
            }
            else
            {
               _loc2_.midY = -_loc2_.midY;
               _loc2_.y = -_loc2_.y;
               _loc2_.r = -_loc2_.r;
            }
         }
      }
      
      override public function update() : void
      {
         phase1 += speed1;
         if(phase1 >= 6.283185307179586)
         {
            phase1 -= 6.283185307179586;
            if(Math.random() > 0.5)
            {
               isAttack = !isAttack;
            }
         }
         if(isAttack)
         {
            phase2 += speed2;
            if(phase2 >= 6.283185307179586)
            {
               phase2 -= 6.283185307179586;
            }
            animSpeed = 0.15;
         }
         else
         {
            animSpeed = 0;
         }
         r = baseAngle + (Math.sin(phase1) * 0.5 + Math.sin(phase2) * 0.2) * isLeft;
      }
   }
}

