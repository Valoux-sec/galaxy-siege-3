package gameObjects.scenes
{
   import engine.MButton;
   import engine.MDisplayObject;
   import engine.MDisplayObjectContainer;
   import engine.MMovieClip;
   import engine.MScene;
   import engine.MStage;
   import engine.achievements.AchievementButton;
   import engine.ads.AdMobManager;
   import engine.ads.GoogleAnality;
   import engine.ads.HiscoreManager;
   import engine.ads.InAppPurc;
   import gameObjects.Module;
   import gameObjects.ShopItem;
   
   public class MainMenu extends MScene
   {
      
      private static var launchTime:Date;
      
      public static var LEADERBOARDID:String = "CgkIg8X2wqsaEAIQAA";
      
      public static var IOS_LEADERBOARDID:String = "galaxysiege2board";
      
      public var facebookBtn:MButton;
      
      public var leadersBtn:MButton;
      
      public var exitBtn:MButton;
      
      public var continueBtn:MButton;
      
      public var resetBtn:MButton;
      
      public var moregamesBtn:MButton;
      
      public var gs3btn:MMovieClip;
      
      public var fader:MDisplayObject;
      
      public function MainMenu()
      {
         var ANDROID_PUBLIC_KEY:String;
         super();
         launchTime = new Date();
         MStage.onExitCallback = function():void
         {
            GoogleAnality.trackEvent("System","Exit","at " + MapScene.getCurrentPlanet().name,(launchTime.time - new Date().time) / 60000);
         };
         GoogleAnality.trackEvent("System","GameLaunched","game started");
         AdMobManager.init("ca-app-pub-5021573984633461/7764381713","ca-app-pub-5021573984633461/7764381713");
         InAppPurc.addOnPurchaseListener("respack1",resPack1onBuy);
         InAppPurc.addOnPurchaseListener("respack2",resPack2onBuy);
         InAppPurc.addOnPurchaseListener("respack3",resPack3onBuy);
         InAppPurc.addOnPurchaseListener("respack4",resPack4onBuy);
         InAppPurc.addOnPurchaseListener("mod_magnet_m",resMagnetBuy);
         InAppPurc.addOnPurchaseListener("mod_fuelreactor_m",resReactorBuy);
         InAppPurc.addOnPurchaseListener("mod_plasma1_m",resPlasmaBuy);
         InAppPurc.addOnPurchaseListener("mod_magnet",resMagnetBuy);
         InAppPurc.addOnPurchaseListener("mod_fuelreactor",resReactorBuy);
         InAppPurc.addOnPurchaseListener("mod_plasma1",resPlasmaBuy);
         ANDROID_PUBLIC_KEY = "MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAhpTzR0HDF5phvY9U0fmeUgszCiHqR7KojR50CMX/LsV47gnPnsRDTKahFVmneNhwfU6kF5orbq47qJM9akfaTGZ0Naco6rFfNTd6tfpv+NzktyZhQ3grCn8veZETWs8als1JaGjA7OWCdzsJX1huQaJNhxI4Jb0KQxGQVPF1HBt71HE920E5T1IGMKSp6MczvCW6rPl4GOPfmDBRsbJZRr3g29+6yIELZWoF42TPXEMI6UtpjkcPQPdm22C3ZQG3tzIJ6PsnegFrzXtGKTT5ReJG8E0mnEyaT/vaaM+UxBjnIv3VucQLYLRvLEW7jpJB0ZiBcbgAZJJAoPoVxQe31wIDAQAB";
         InAppPurc.initInAps(ANDROID_PUBLIC_KEY,"");
      }
      
      public static function openWalkg() : void
      {
      }
      
      public static function buyByClicketButtonName() : void
      {
         var _loc1_:String = MButton.clickedButton.name;
         InAppPurc.consume(_loc1_);
         InAppPurc.buy(_loc1_);
         GoogleAnality.trackEvent("System","purchase",_loc1_);
      }
      
      private static function resPack1onBuy(param1:Boolean) : void
      {
         if(!param1)
         {
            SceneBase.addResources(500,50);
         }
      }
      
      private static function resPack2onBuy(param1:Boolean) : void
      {
         if(!param1)
         {
            SceneBase.addResources(1000,100);
         }
      }
      
      private static function resPack3onBuy(param1:Boolean) : void
      {
         if(!param1)
         {
            SceneBase.addResources(2500,250);
         }
      }
      
      private static function resPack4onBuy(param1:Boolean) : void
      {
         if(!param1)
         {
            SceneBase.addResources(5000,500);
         }
      }
      
      private static function moduleAlreadyPresent(param1:String) : Boolean
      {
         for each(var _loc2_:Module in Shop.alreadyExistPremiumModules)
         {
            if(_loc2_.name == param1)
            {
               Shop.alreadyExistPremiumModules.splice(Shop.alreadyExistPremiumModules.indexOf(_loc2_),1);
               return true;
            }
         }
         return false;
      }
      
      private static function resMagnetBuy(param1:Boolean) : void
      {
         if(param1 && moduleAlreadyPresent("mod_magnet"))
         {
            return;
         }
         var _loc2_:Module = SceneBase.addModuleInitial("mod_magnet",NaN,NaN,false);
         _loc2_.x = -130;
         _loc2_.y = -330;
         ShopItem.refreshAll();
      }
      
      private static function resReactorBuy(param1:Boolean) : void
      {
         if(param1 && moduleAlreadyPresent("mod_fuelReactor"))
         {
            return;
         }
         var _loc2_:Module = SceneBase.addModuleInitial("mod_fuelReactor",NaN,NaN,false);
         _loc2_.x = -130;
         _loc2_.y = -330;
         ShopItem.refreshAll();
      }
      
      private static function resPlasmaBuy(param1:Boolean) : void
      {
         if(param1 && moduleAlreadyPresent("mod_plasma1"))
         {
            return;
         }
         var _loc2_:Module = SceneBase.addModuleInitial("mod_plasma1",NaN,NaN,false);
         _loc2_.x = -130;
         _loc2_.y = -330;
         ShopItem.refreshAll();
      }
      
      public static function showLeaderboard() : void
      {
         HiscoreManager.showLeaderboard(LEADERBOARDID,IOS_LEADERBOARDID);
      }
      
      public static function submit(param1:int) : void
      {
         HiscoreManager.submitScores(LEADERBOARDID,param1,IOS_LEADERBOARDID);
      }
      
      public static function shareFB() : void
      {
      }
      
      override public function onShow() : void
      {
         if(gs3btn)
         {
            if(!AchievementButton.isGived("WINNER"))
            {
               if(GameplayScene.currentLevel < 5)
               {
                  gs3btn.visible = false;
               }
            }
         }
         var _loc1_:MDisplayObjectContainer = getChildrenByName("container") as MDisplayObjectContainer;
         if(_loc1_)
         {
            facebookBtn = _loc1_.getChildrenByName("facebookBtn") as MButton;
            leadersBtn = _loc1_.getChildrenByName("leadersBtn") as MButton;
            exitBtn = _loc1_.getChildrenByName("exitBtn") as MButton;
            continueBtn = _loc1_.getChildrenByName("continueBtn") as MButton;
            resetBtn = _loc1_.getChildrenByName("resetBtn") as MButton;
            moregamesBtn = _loc1_.getChildrenByName("moregamesBtn") as MButton;
         }
         Shop.initShop();
         MapScene.initMap();
         GameplayScene.bgSetup();
         if(!exitBtn)
         {
         }
         if(facebookBtn)
         {
            trace("holder");
         }
         if(moregamesBtn)
         {
            moregamesBtn.remove();
         }
         if(leadersBtn)
         {
            leadersBtn.visible = true;
         }
         if(continueBtn)
         {
            continueBtn.visible = GameplayScene.continuePossible();
         }
         if(resetBtn)
         {
            resetBtn.visible = GameplayScene.continuePossible();
         }
         if(fader)
         {
            fader.visible = true;
         }
      }
   }
}

