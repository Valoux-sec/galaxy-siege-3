package gameObjects
{
   public class AlienShootLair extends AlienEgg
   {
      
      public function AlienShootLair()
      {
         super();
      }
      
      override public function constructor() : void
      {
         super.constructor();
         bulletType = Galaxy.bulletType;
         currentDelay = Math.random() * delay;
      }
      
      override public function baseShoot() : Boolean
      {
         findClosestTarget();
         if(target)
         {
            shoot(x_Global + cos_Global * 18,y_Global + sin_Global * 18,r);
            return true;
         }
         return false;
      }
   }
}

