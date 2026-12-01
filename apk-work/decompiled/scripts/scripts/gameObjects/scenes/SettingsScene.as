package gameObjects.scenes
{
   import engine.MButton;
   import engine.MScene;
   import gameObjects.Background;
   
   public class SettingsScene extends MScene
   {
      
      public var bg:Background;
      
      public var resetBtn:MButton;
      
      public var contBtn:MButton;
      
      public var homeBtn:MButton;
      
      public function SettingsScene()
      {
         super();
      }
      
      override public function onShow() : void
      {
         bg.seed(697,true);
      }
   }
}

