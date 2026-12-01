package gameObjects
{
   import engine.MDisplayObjectContainer;
   import engine.MSprite;
   import engine.MStage;
   import gameObjects.scenes.GameplayScene;
   
   public class Flash extends MDisplayObjectContainer
   {
      
      public var line:MSprite;
      
      public var star:MSprite;
      
      public var target:MSprite;
      
      private var phase:Number;
      
      public function Flash()
      {
         super();
      }
      
      override public function constructor() : void
      {
         phase = 0;
      }
      
      override public function update() : void
      {
         phase += 0.1;
         if(phase > 11)
         {
            GameplayScene.takeLootToHAngar();
            MStage.closeCurrentScene();
            remove();
            return;
         }
      }
   }
}

