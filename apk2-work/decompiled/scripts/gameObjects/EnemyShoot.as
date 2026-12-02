package gameObjects
{
   import engine.system.stepTo;
   import gameObjects.scenes.GameplayScene;
   
   public class EnemyShoot extends Enemy
   {
      
      private static var toR:Number = 0;
      
      public function EnemyShoot()
      {
         super();
      }
      
      override public function constructor() : void
      {
         super.constructor();
         newR();
      }
      
      private function newR() : void
      {
         toR = 3.141592653589793 * (0.3 + Math.random() * 0.4);
      }
      
      override public function attackProcess() : void
      {
         if(Math.random() > 0.98)
         {
            toR = Math.atan2(target.y_Global - y_Global,target.x_Global - x_Global) - 0.2 + Math.random() * 0.4;
         }
         if(dist(target) < quadRange + target.boundingR)
         {
            if(damage > 0)
            {
               if(delay < 0)
               {
                  if(!GameplayScene.winned)
                  {
                     delay = firerate;
                     GameplayScene.shootBullet(x_Global + cos_Global * 15,y_Global + sin_Global * 15,target,damage);
                  }
               }
            }
            xSpeed *= 0.8;
            ySpeed = stepTo(ySpeed,-1,0.13);
         }
         rSpeed += (toR - r_Global) / boundingR;
         rSpeed *= 0.89;
      }
   }
}

