package gameObjects
{
   import engine.MFillSprite;
   import gameObjects.scenes.GameplayScene;
   
   public class GalaxyRecord extends MFillSprite
   {
      
      public function GalaxyRecord()
      {
         super();
      }
      
      override public function constructor() : void
      {
         y = -10;
      }
      
      override public function update() : void
      {
         if(GameplayScene.time == 2)
         {
            remove();
         }
         y += GameplayScene.levelShift;
         if(y > 480)
         {
            remove();
         }
      }
   }
}

