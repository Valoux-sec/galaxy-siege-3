package gameObjects
{
   import engine.MDisplayObjectContainer;
   import engine.MEngine;
   import engine.MScene;
   import engine.MStage;
   import gameObjects.scenes.MainMenu;
   
   public class LogoAligner extends MDisplayObjectContainer
   {
      
      private static var sceneAligned:MScene;
      
      public function LogoAligner()
      {
         super();
      }
      
      override public function update() : void
      {
         var _loc2_:Number = NaN;
         var _loc1_:Number = NaN;
         if(MainMenu.logo)
         {
            if(sceneAligned != MStage.currentScene)
            {
               sceneAligned = MStage.currentScene;
               _loc2_ = MEngine.sizeMultiplierX;
               _loc1_ = MEngine.sizeMultiplierY;
               MainMenu.logo.scaleX = scaleX * _loc2_;
               MainMenu.logo.scaleY = scaleY * _loc1_;
               MainMenu.logo.x = (x_Global - 128 * scaleX) * _loc2_;
               MainMenu.logo.y = (y_Global - 32 * scaleY) * _loc1_;
            }
         }
      }
   }
}

