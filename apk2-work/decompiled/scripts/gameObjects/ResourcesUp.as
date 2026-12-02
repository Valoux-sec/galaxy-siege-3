package gameObjects
{
   public class ResourcesUp extends Module
   {
      
      public function ResourcesUp()
      {
         super();
      }
      
      override public function landing() : void
      {
         super.landing();
         if(ship)
         {
            Ship.chanceToRes -= Ship.chanceToRes * 0.1;
         }
      }
   }
}

