package gameObjects
{
   import engine.MSprite;
   import gameObjects.scenes.GameplayScene;
   
   public class BG_oject extends MSprite
   {
      
      public function BG_oject()
      {
         super();
      }
      
      override public function update() : void
      {
         y += GameplayScene.levelShift * scale;
         if(y > 240 + h_Global)
         {
            y = -h_Global - 240;
         }
         else if(y < -240 - h_Global)
         {
            y = 240 + h_Global;
         }
         if(x > 375 + w_Global)
         {
            x = -w_Global - 375;
         }
         else if(x < -w_Global - 375)
         {
            x = 375 + w_Global;
         }
      }
   }
}

