package gameObjects
{
   import engine.Lib;
   import engine.MButton;
   import engine.MDisplayObjectContainer;
   import engine.MMovieClip;
   import engine.MSprite;
   import engine.MTextField;
   import engine.achievements.AchievementButton;
   import engine.achievements.MSelectionHighlighter;
   import engine.tween.HideTween;
   import flash.geom.Point;
   import gameObjects.scenes.GameplayScene;
   import gameObjects.scenes.Hangar;
   
   public class LevelCongrats extends MDisplayObjectContainer
   {
      
      private static var circle:MDisplayObjectContainer;
      
      private static var descFrame:DescriptionFrame;
      
      public var c:MDisplayObjectContainer;
      
      public var rc:MDisplayObjectContainer;
      
      private var delay:int;
      
      public function LevelCongrats()
      {
         super();
      }
      
      public static function describeModule() : void
      {
         if(!descFrame)
         {
            descFrame = GameplayScene.currentScene.descFrame;
         }
         var _loc3_:Module = MButton.clickedButton.parent.childrens[1];
         var _loc4_:String = MButton.clickedButton.parent.name;
         _loc4_ = _loc4_.replace("a","b");
         var _loc1_:MDisplayObjectContainer = MButton.clickedButton.parent.parent.getChildrenByName(_loc4_) as MDisplayObjectContainer;
         var _loc2_:Module = _loc1_.childrens[1];
         if(_loc2_ && _loc2_ == _loc3_)
         {
            _loc2_ = null;
         }
         descFrame.show(_loc3_.getTitle(),_loc3_.getDescTextEx(_loc2_));
         descFrame.parent.addChild(descFrame);
         (MButton.clickedButton.parent.parent.parent.getChildrenByName("selection") as MSelectionHighlighter).select(_loc3_);
         circle = MButton.clickedButton.parent.parent.parent.getChildrenByName("circle") as MDisplayObjectContainer;
         circle.x = _loc3_.x_Global;
         circle.y = _loc3_.y_Global;
         circle.scale = _loc3_.range / 125;
         circle.visible = true;
      }
      
      public static function selectAvard() : void
      {
         var _loc2_:String = null;
         var _loc4_:String = MButton.clickedButton.name;
         var _loc1_:MDisplayObjectContainer = MButton.clickedButton.parent;
         HideTween.hideIt(_loc1_.getChildrenByName("1"));
         if(_loc1_.getChildrenByName("2"))
         {
            HideTween.hideIt(_loc1_.getChildrenByName("2"));
         }
         if(circle)
         {
            HideTween.hideIt(circle);
         }
         (_loc1_.getChildrenByName("ma" + _loc4_) as MMovieClip).play();
         (_loc1_.getChildrenByName("mb" + _loc4_) as MMovieClip).play();
         (_loc1_.getChildrenByName("a" + _loc4_) as MMovieClip).play();
         if(_loc4_ == "1")
         {
            _loc2_ = "2";
         }
         else
         {
            _loc2_ = "1";
         }
         if(_loc1_.getChildrenByName("ma" + _loc2_))
         {
            HideTween.hideIt(_loc1_.getChildrenByName("ma" + _loc2_));
            HideTween.hideIt(_loc1_.getChildrenByName("mb" + _loc2_));
            HideTween.hideIt(_loc1_.getChildrenByName("a" + _loc2_));
         }
         _loc1_ = _loc1_.getChildrenByName("ma" + _loc4_) as MDisplayObjectContainer;
         if(descFrame)
         {
            descFrame.hide();
         }
         var _loc3_:Module = _loc1_.childrens[1];
         Hangar.unlockModule(_loc3_.type,_loc3_.level);
         if(_loc3_.level == 20)
         {
            AchievementButton.giveIt("UPGRADE20");
         }
         GameplayScene.winOkClick();
      }
      
      public static function showRewardModules(param1:MDisplayObjectContainer) : void
      {
         var _loc8_:int = 0;
         var _loc2_:Point = null;
         var _loc4_:int = 0;
         var _loc9_:int = 0;
         var _loc5_:Module = null;
         var _loc7_:Module = null;
         var _loc3_:MButton = null;
         Random.seed(Galaxy.SEED);
         var _loc6_:int = 0;
         _loc8_ = 1;
         while(_loc8_ <= 2)
         {
            if(_loc2_)
            {
               _loc2_ = AwardRecord.getRandomTypeAndLevel(GameplayScene.getCurrentLevelNum(),_loc2_.x);
            }
            else
            {
               _loc2_ = AwardRecord.getRandomTypeAndLevel(GameplayScene.getCurrentLevelNum());
            }
            if(_loc2_)
            {
               _loc4_ = _loc2_.x;
               _loc9_ = _loc2_.y;
               _loc5_ = (param1.getChildrenByName("ma" + _loc8_) as MDisplayObjectContainer).getChildrenByName("m") as Module;
               _loc5_.type = _loc4_;
               _loc5_.level = _loc9_;
               _loc7_ = (param1.getChildrenByName("mb" + _loc8_) as MDisplayObjectContainer).getChildrenByName("m") as Module;
               if(_loc9_ > 1)
               {
                  _loc7_.level = _loc9_ - 1;
                  _loc7_.type = _loc4_;
               }
               else
               {
                  _loc7_.parent.getChildrenByName("b").remove();
                  (_loc7_.parent as MSprite).animation = 70;
                  _loc7_.remove();
               }
               _loc6_++;
            }
            _loc8_++;
         }
         if(_loc6_ == 0)
         {
            _loc3_ = param1.getChildrenByName("okBtn") as MButton;
            _loc3_.visible = true;
            while(param1.childrens.length > 3)
            {
               param1.getChildrenAt(3).remove();
            }
            param1.addChild(_loc3_);
         }
         else if(_loc6_ == 1)
         {
            while(param1.childrens.length > 7)
            {
               param1.getChildrenAt(7).remove();
            }
         }
      }
      
      override public function constructor() : void
      {
         circle = null;
         descFrame = null;
         delay = 0;
         (c.getChildrenByName("title") as MTextField).setText(Galaxy.name);
         (rc.getChildrenByName("revard") as MTextField).setText(Galaxy.rewardCrystals.toString());
         Gun.lockAll = true;
         showRewardModules(c);
      }
      
      override public function update() : void
      {
         var _loc1_:MMovieClip = null;
         delay = delay + 1;
         if(delay == 50)
         {
            _loc1_ = Lib.loadObject("motherBase") as MMovieClip;
            GameplayScene.currentScene.layer.addChildAfter(_loc1_,GameplayScene.ship);
            _loc1_.x -= GameplayScene.currentScene.layer.x;
            _loc1_.y -= GameplayScene.currentScene.layer.y;
         }
      }
   }
}

