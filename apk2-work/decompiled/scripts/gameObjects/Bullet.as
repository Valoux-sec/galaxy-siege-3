package gameObjects
{
   import engine.MSprite;
   import flash.geom.Point;
   import gameObjects.scenes.GameplayScene;
   
   public class Bullet extends MSprite
   {
      
      private static var p:Point = new Point();
      
      private var target:Unit;
      
      public var speed:Number;
      
      public var damage:int;
      
      public function Bullet()
      {
         super();
      }
      
      public function init(param1:Number, param2:Number, param3:Unit, param4:int) : void
      {
         this.target = param3;
         this.damage = param4;
         x_Global = x = param1;
         y_Global = y = param2;
         speedToTarget();
         GameplayScene.bullets.addChild(this);
      }
      
      override public function update() : void
      {
         var _loc1_:Number = NaN;
         if(target)
         {
            if(target.HP <= 0)
            {
               target = null;
            }
            else
            {
               _loc1_ = target.x_Global - x_Global;
               _loc1_ *= _loc1_;
               _loc1_ += (target.y_Global - y_Global) * (target.y_Global - y_Global);
               if(_loc1_ <= target.boundingR)
               {
                  Shield.damageX = x;
                  Shield.damageY = y;
                  target.onDamage(damage);
                  animation = 150;
                  target = null;
                  xSpeed *= 0.2;
                  ySpeed *= 0.2;
               }
               else
               {
                  speedToTarget();
               }
            }
         }
         else
         {
            alpha -= 0.1;
            if(alpha <= 0)
            {
               remove();
            }
         }
      }
      
      private function speedToTarget() : void
      {
         p.x = target.x_Global - x_Global;
         p.y = target.y_Global - y_Global;
         p.normalize(speed);
         xSpeed = p.x;
         ySpeed = p.y;
      }
   }
}

