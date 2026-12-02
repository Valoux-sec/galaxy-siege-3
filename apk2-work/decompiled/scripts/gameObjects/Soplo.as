package gameObjects
{
   import engine.MSprite;
   
   public class Soplo extends MSprite
   {
      
      public static var off:Boolean = true;
      
      public function Soplo()
      {
         super();
      }
      
      override public function update() : void
      {
         if(off)
         {
            animation = 100;
         }
         else
         {
            animation = 46;
         }
      }
   }
}

