package
{
   import engine.MSprite;
   
   public class Star extends MSprite
   {
      
      public function Star()
      {
         super();
      }
      
      override public function constructor() : void
      {
         x_Global = 4;
         y_Global = 4;
         scale = 0.3 + Math.random() * 0.7;
         rSpeed = -0.1 + Math.random() * 0.2;
      }
      
      override public function update() : void
      {
         xSpeed *= 0.95;
         ySpeed *= 0.95;
         ySpeed += 0.2;
         if(outOfScreen())
         {
            remove();
         }
      }
   }
}

