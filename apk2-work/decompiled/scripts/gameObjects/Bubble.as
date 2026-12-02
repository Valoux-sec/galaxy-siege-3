package gameObjects
{
   import engine.MSprite;
   import engine.system.stepTo;
   
   public class Bubble extends MSprite
   {
      
      public var alphaSpeed:Number;
      
      public function Bubble()
      {
         super();
      }
      
      override public function constructor() : void
      {
         scale = 0.4 + Math.random() * 0.6;
      }
      
      override public function update() : void
      {
         xSpeed = stepTo(xSpeed,-2 + Math.random() * 4,0.2);
         ySpeed = stepTo(ySpeed,-1,0.2);
         xSpeed *= 0.9;
         ySpeed *= 0.9;
         alpha += alphaSpeed;
         if(alpha <= 0)
         {
            remove();
         }
      }
   }
}

