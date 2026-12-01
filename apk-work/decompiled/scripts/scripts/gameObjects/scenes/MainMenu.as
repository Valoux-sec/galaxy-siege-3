package gameObjects.scenes
{
   import engine.MButton;
   import engine.MDisplayObject;
   import engine.MEngine;
   import engine.MScene;
   import engine.MStage;
   import engine.achievements.AchievementButton;
   import engine.ads.GoogleAnality;
   import engine.ads.HiscoreManager;
   import engine.ads.InAppPurc;
   import engine.ads.RateBoxManager;
   import flash.display.Sprite;
   import gameObjects.Background;
   
   public class MainMenu extends MScene
   {
      
      private static var spilAPI:*;
      
      public static var logo:Sprite;
      
      public static var LEADERBOARDID:String = "CgkIi_qovecDEAIQBg";
      
      public static var IOS_LEADERBOARDID:String = "";
      
      public var exitBtn:MButton;
      
      public var fader:MDisplayObject;
      
      private var needIit:Boolean;
      
      public function MainMenu()
      {
         super();
         MStage.onExitCallback = function():void
         {
            GoogleAnality.trackEvent("System","Exit","at level " + GameplayScene.currentLevelX + "," + GameplayScene.currentLevelY);
         };
         GoogleAnality.trackEvent("System","GameLaunched","game started");
         needIit = true;
         HiscoreManager.showAfterSubmit = false;
      }
      
      private static function onContextLose() : void
      {
         Galaxy.recreateTexturesAfterContextLose();
         Player.recreateTextures(true);
         Background.createBGtextures();
      }
      
      public static function moreGames() : void
      {
         showLeaderboard();
      }
      
      public static function onLogoClick() : void
      {
         if(logo)
         {
            (logo as Object).action();
         }
      }
      
      public static function buyByClicketButtonName() : void
      {
         var _loc1_:String = MButton.clickedButton.name;
         InAppPurc.consume(_loc1_);
         InAppPurc.buy(_loc1_);
         GoogleAnality.trackEvent("System","purchase",_loc1_);
      }
      
      public static function mobileSubmitClick() : void
      {
         submit(GameplayScene.getCurrentLevelNum());
      }
      
      public static function submit(param1:int) : void
      {
         HiscoreManager.submitScores(LEADERBOARDID,param1,IOS_LEADERBOARDID);
      }
      
      public static function showLeaderboard() : void
      {
         HiscoreManager.showLeaderboard(LEADERBOARDID,IOS_LEADERBOARDID);
      }
      
      public static function rateboxShow() : void
      {
         RateBoxManager.incrementEvent(2,5,2,0);
      }
      
      public static function remakeTitle() : void
      {
         var _loc2_:int = 0;
         var _loc1_:int = Math.random() * 100000;
         _loc2_ = 56;
         while(_loc2_ <= 67)
         {
            Player.makeLetter(_loc2_);
            _loc2_++;
         }
      }
      
      private static function onAchiGived(param1:AchievementButton) : void
      {
      }
      
      override public function onShow() : void
      {
         MEngine.onContextCreatedCallback = onContextLose;
         if(!exitBtn)
         {
         }
         AchievementButton.giveCallback = onAchiGived;
         if(needIit)
         {
            Galaxy.init();
            Player.init();
            needIit = false;
         }
         if(fader)
         {
            fader.visible = true;
         }
      }
   }
}

