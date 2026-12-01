package gameObjects
{
   public class AlienBaseUnit extends AlienEgg
   {
      
      public function AlienBaseUnit()
      {
         super();
      }
      
      override public function baseShoot() : Boolean
      {
         return false;
      }
   }
}

