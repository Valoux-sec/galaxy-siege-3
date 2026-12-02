package gameObjects
{
   import gameObjects.scenes.GameplayScene;
   
   public class RocketBig extends Rocket
   {
      
      public function RocketBig()
      {
         super();
      }
      
      override public function detonate() : void
      {
         var _loc1_:Number = 90 / target.boundingR;
         target.onDamage(damage);
         target.xSpeed = xSpeed * _loc1_;
         target.ySpeed = ySpeed * _loc1_;
         target.rSpeed = (Math.random() - 0.5) * _loc1_;
         GameplayScene.spawnExlpodeBig(x,y);
      }
   }
}

