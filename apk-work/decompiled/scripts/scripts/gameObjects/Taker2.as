package gameObjects
{
   import engine.system.stepToR;
   import gameObjects.scenes.GameplayScene;
   
   public class Taker2 extends Taker
   {
      
      public function Taker2()
      {
         super();
      }
      
      override public function goBackProcess() : void
      {
         x -= GameplayScene.ship.xSpeed;
         y -= GameplayScene.ship.ySpeed;
         r = stepToR(r,Math.atan2(module.y - y,module.x - x),0.08);
         xSpeed += Math.cos(r) * 0.13;
         ySpeed += Math.sin(r) * 0.13;
         xSpeed *= 0.95;
         ySpeed *= 0.95;
      }
      
      override public function goOnProcess() : void
      {
         x -= GameplayScene.ship.xSpeed;
         y -= GameplayScene.ship.ySpeed;
         var _loc1_:Number = target.x_Global - x_Global;
         var _loc2_:Number = target.y_Global - y_Global;
         r = stepToR(r,Math.atan2(_loc2_,_loc1_),0.08);
         xSpeed += Math.cos(r) * 0.13;
         ySpeed += Math.sin(r) * 0.13;
         xSpeed *= 0.95;
         ySpeed *= 0.95;
      }
   }
}

