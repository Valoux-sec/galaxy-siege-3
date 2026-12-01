package engine.achievements
{
   import engine.Lib;
   import engine.MButton;
   import engine.MDisplayObjectContainer;
   import engine.MStage;
   import engine.ads.HiscoreManager;
   import engine.system.Settings;
   import flash.utils.setInterval;
   
   public class AchievementButton extends MButton
   {
      
      public static var giveCallback:Function;
      
      private static var isModifed:Boolean;
      
      public static var achivements:Array;
      
      public var APIname:String;
      
      public var androidAchievementID:String;
      
      public var pic:int;
      
      public var pic_noGived:int;
      
      public var countToGive:int;
      
      private var isModifedThis:Boolean = false;
      
      public var needAnim:Boolean;
      
      public var gived:Boolean;
      
      public var currentCounter:int;
      
      public function AchievementButton()
      {
         super();
      }
      
      public static function reloadAll() : void
      {
         for each(var _loc1_:AchievementButton in achivements)
         {
            _loc1_.load();
         }
      }
      
      public static function saveAll() : void
      {
         for each(var _loc1_:AchievementButton in achivements)
         {
            if(_loc1_.isModifedThis)
            {
               _loc1_.save();
            }
         }
      }
      
      private static function checkAchievementsExist() : void
      {
         if(!achivements)
         {
            var _loc1_:TrophyRoom = TrophyRoom;
            if(!engine.achievements.TrophyRoom._instance)
            {
               engine.achievements.TrophyRoom._instance = engine.Lib.loadScene("trophyRoom") as engine.achievements.TrophyRoom;
            }
            engine.achievements.TrophyRoom._instance.alpha = 1;
         }
      }
      
      private static function flushingProcess() : void
      {
         if(isModifed)
         {
            saveAll();
            isModifed = false;
         }
      }
      
      public static function currentCount(param1:String) : int
      {
         checkAchievementsExist();
         return AchievementButton(achivements[param1]).currentCounter;
      }
      
      public static function resetCount(param1:String, param2:int = 0) : void
      {
         checkAchievementsExist();
         var _loc3_:AchievementButton = achivements[param1] as AchievementButton;
         _loc3_.currentCounter = param2;
      }
      
      public static function giveIt(param1:String, param2:int = 1) : void
      {
         var _loc3_:AchievementButton = null;
         checkAchievementsExist();
         if(!isGived(param1))
         {
            _loc3_ = achivements[param1] as AchievementButton;
            _loc3_.currentCounter += param2;
            if(_loc3_.currentCounter >= _loc3_.countToGive)
            {
               if(giveCallback != null)
               {
                  giveCallback(_loc3_);
               }
               _loc3_.needAnim ||= !_loc3_.gived;
               _loc3_.gived = true;
               Settings.writePermanent("A_" + _loc3_.name,true);
               Notify.notify(_loc3_.pic,achiNotifyClick);
               if(_loc3_.androidAchievementID)
               {
                  HiscoreManager.unlockAchievement(_loc3_.androidAchievementID,_loc3_.name);
               }
            }
            else
            {
               isModifed = true;
               _loc3_.isModifedThis = true;
            }
         }
      }
      
      private static function achiNotifyClick() : void
      {
         MStage.showItSceneNow("trophyRoom");
      }
      
      public static function isGived(param1:String) : Boolean
      {
         checkAchievementsExist();
         if(achivements[param1])
         {
            return (achivements[param1] as AchievementButton).gived;
         }
         return true;
      }
      
      override public function constructor() : void
      {
         super.constructor();
         var _loc1_:MDisplayObjectContainer = parent;
         while(_loc1_)
         {
            if(_loc1_ is TrophyRoom)
            {
               break;
            }
            _loc1_ = _loc1_.parent;
            if(!_loc1_)
            {
               trace("Achievements must be created inside trophyRoom scene only.");
               return;
            }
         }
         if(!achivements)
         {
            setInterval(flushingProcess,10000);
            achivements = [];
         }
         var _loc2_:TrophyRoom = TrophyRoom;
         if(!engine.achievements.TrophyRoom._instance)
         {
            engine.achievements.TrophyRoom._instance = engine.Lib.loadScene("trophyRoom") as engine.achievements.TrophyRoom;
         }
         callback = engine.achievements.TrophyRoom._instance.showADesc;
         pic = animation;
         load();
         needAnim = false;
         achivements[name] = this;
      }
      
      private function load() : void
      {
         gived = Settings.readPermanent("A_" + name);
         currentCounter = Settings.readPermanent("AC_" + name);
      }
      
      private function save() : void
      {
         Settings.writePermanent("AC_" + name,currentCounter);
         isModifedThis = false;
      }
   }
}

