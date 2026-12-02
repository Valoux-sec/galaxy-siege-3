package engine.achievements
{
   import engine.Lib;
   import engine.MButton;
   import engine.MFillSprite;
   import engine.MScene;
   import engine.MSprite;
   import engine.MStage;
   import engine.sound.Sounder;
   import engine.system.MLocale;
   import engine.system.formatPoints;
   import engine.system.stepToR;
   
   public class TrophyRoom extends MScene
   {
      
      public static var space:Number = 134;
      
      private static var _instance:TrophyRoom;
      
      private static var animDelay:int;
      
      public var showAnimationSound:int = 0;
      
      public var selection:MSelectionHighlighter;
      
      public var container:MScrollLayer;
      
      public var bg:MFillSprite;
      
      public var pane:DescriptionPane;
      
      private var selectedAchievement:AchievementButton;
      
      private var px:Number = 0;
      
      private var py:Number = 0;
      
      public function TrophyRoom()
      {
         super();
         var _loc1_:Number = stepToR(0,0,0);
      }
      
      public static function get instance() : TrophyRoom
      {
         if(!_instance)
         {
            _instance = Lib.loadScene("trophyRoom") as TrophyRoom;
         }
         return _instance;
      }
      
      public static function spawnStar(param1:Number, param2:Number, param3:int = 15) : void
      {
         var _loc4_:MSprite = null;
         while(param3 > 0)
         {
            _loc4_ = Lib.loadObject("star");
            _loc4_.x = param1 - 5 + Math.random() * 10;
            _loc4_.y = param2 - 5 + Math.random() * 10;
            _loc4_.xSpeed = -15 + Math.random() * 30;
            _loc4_.ySpeed = -15 + Math.random() * 30;
            MStage.currentScene.addChild(_loc4_);
            param3--;
         }
      }
      
      public function hideADesc() : void
      {
         if(pane)
         {
            pane.hideText();
         }
      }
      
      override public function destructor() : void
      {
         TrophyRoom._instance = null;
         trace("trophyRoom destroy");
      }
      
      public function showADesc() : void
      {
         var _loc3_:String = null;
         var _loc2_:String = null;
         var _loc1_:AchievementButton = AchievementButton.achivements[MButton.clickedButton.name];
         selectedAchievement = _loc1_;
         if(_loc1_)
         {
            if(selection)
            {
               selection.select(MButton.clickedButton);
            }
            _loc3_ = MLocale.g("A_" + _loc1_.name);
            _loc3_ = _loc3_.replace("%",formatPoints(_loc1_.countToGive,""));
            if(_loc1_.gived)
            {
               _loc2_ = MLocale.g("AG_" + _loc1_.name);
            }
            else
            {
               _loc2_ = MLocale.g("AN_" + _loc1_.name);
               if(_loc1_.countToGive > 1)
               {
                  _loc2_ = _loc2_ + "\n" + MLocale.g("CURRENTCOUNT:") + " " + formatPoints(_loc1_.currentCounter,"");
               }
            }
            if(container)
            {
               container.scrollTo(_loc1_);
            }
         }
         _loc2_ = _loc2_.replace("\r","\n");
         _loc2_ = _loc2_.replace("%",formatPoints(_loc1_.countToGive,""));
         if(pane)
         {
            pane.setDesc(_loc3_,_loc2_);
         }
      }
      
      override public function onShow() : void
      {
         for each(var _loc2_:AchievementButton in AchievementButton.achivements)
         {
            Notify.hideByPic(_loc2_.pic);
         }
         animDelay = 18;
         for each(var _loc1_:AchievementButton in AchievementButton.achivements)
         {
            if(_loc1_.gived && !_loc1_.needAnim)
            {
               _loc1_.animation = _loc1_.pic;
            }
            else
            {
               _loc1_.animation = _loc1_.pic_noGived;
            }
         }
         if(MButton.clickedButton && AchievementButton.achivements[MButton.clickedButton.name])
         {
            showADesc();
         }
         else
         {
            hideADesc();
            selectedAchievement = null;
         }
      }
      
      private function getAchiveNeedAnim() : AchievementButton
      {
         for each(var _loc1_:AchievementButton in AchievementButton.achivements)
         {
            if(_loc1_.needAnim && _loc1_ != selectedAchievement)
            {
               return _loc1_;
            }
         }
         if(selectedAchievement && selectedAchievement.needAnim)
         {
            return selectedAchievement;
         }
         return null;
      }
      
      override public function update() : void
      {
         var _loc1_:AchievementButton = null;
         animDelay = animDelay - 1;
         if(animDelay === 0)
         {
            _loc1_ = getAchiveNeedAnim();
            if(_loc1_)
            {
               if(container)
               {
                  container.scrollTo(_loc1_,scrolledToAchievement);
               }
            }
         }
         if(container && bg)
         {
            bg.x_shift += (container.x - px) / -500;
            bg.y_shift += (container.y - py) / -500;
            px = container.x;
            py = container.y;
         }
      }
      
      private function scrolledToAchievement() : void
      {
         Sounder.snd(showAnimationSound);
         var _loc1_:AchievementButton = getAchiveNeedAnim();
         spawnStar(_loc1_.x_Global,_loc1_.y_Global,20);
         MButton.clickedButton = _loc1_;
         showADesc();
         _loc1_.needAnim = false;
         _loc1_.animation = _loc1_.pic;
         animDelay = 60;
      }
   }
}

