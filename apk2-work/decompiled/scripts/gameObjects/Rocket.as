package gameObjects
{
   import engine.MSprite;
   import engine.sound.Sounder;
   import engine.system.stepTo;
   import gameObjects.scenes.GameplayScene;
   
   public class Rocket extends MSprite
   {
      
      public var damage:int;
      
      public var target:Unit;
      
      public var launchSnd:int = 0;
      
      public var explodeSnd:int = 0;
      
      private var timer:int;
      
      public function Rocket()
      {
         super();
      }
      
      override public function constructor() : void
      {
         timer = 410;
      }
      
      override public function update() : void
      {
         timer = timer - 1;
         if(!target)
         {
            alpha -= 0.05;
            scale *= 0.99;
            if(alpha <= 0)
            {
               remove();
            }
            return;
         }
         if(target.currentHP <= 0)
         {
            refindTarget();
            if(!target || timer < 0)
            {
               target = null;
               rSpeed = Math.random() - 0.5;
            }
         }
         else
         {
            if((target.x_Global - x) * (target.x_Global - x) + (target.y_Global - y) * (target.y_Global - y) <= target.boundingR)
            {
               detonate();
               remove();
               return;
            }
            r = Math.atan2(target.y_Global - y,target.x_Global - x);
            xSpeed = stepTo(xSpeed,cos_Global * 5,0.2);
            ySpeed = stepTo(ySpeed,sin_Global * 5,0.2);
         }
      }
      
      public function refindTarget() : void
      {
         target = target.getBiggestAlive(GameplayScene.allEnemies,100000);
      }
      
      public function detonate() : void
      {
         var _loc1_:Number = 61 / target.boundingR;
         target.onDamage(damage);
         target.xSpeed = xSpeed * _loc1_;
         target.ySpeed = ySpeed * _loc1_;
         target.rSpeed = (Math.random() - 0.5) * _loc1_;
         GameplayScene.spawnExlpodeMid(x,y);
         Sounder.snd(explodeSnd);
      }
   }
}

