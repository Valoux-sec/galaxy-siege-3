package gameObjects
{
   import flash.geom.Point;
   
   public class DronTaker2 extends DronTaker
   {
      
      private var p:Point = new Point();
      
      public function DronTaker2()
      {
         super();
      }
      
      override protected function retireProcess() : void
      {
         p.x = xd;
         p.y = yd;
         p.normalize(50);
         xSpeed += p.x / 190;
         ySpeed += p.y / 190;
         xSpeed *= 0.95;
         ySpeed *= 0.95;
         r = Math.atan2(ySpeed,xSpeed);
      }
      
      override protected function goOnProcess() : void
      {
         retireProcess();
      }
      
      override protected function onFlyOut() : void
      {
         p.x = resTarget.x - x;
         p.y = resTarget.y - y;
         p.normalize(5);
         xSpeed = p.y;
         ySpeed = p.x;
      }
   }
}

