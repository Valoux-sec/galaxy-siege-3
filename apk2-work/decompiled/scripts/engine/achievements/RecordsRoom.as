package engine.achievements
{
   import engine.Lib;
   import engine.MButton;
   import engine.MDisplayObject;
   import engine.MMovieClip;
   import engine.MScene;
   import engine.MSprite;
   import engine.MStage;
   import engine.MTextField;
   import engine.ads.HiscoreManager;
   import engine.system.Settings;
   import flash.utils.Dictionary;
   
   public class RecordsRoom extends MScene
   {
      
      private static var instance:RecordsRoom;
      
      private static var showedPage:int;
      
      private static var isDescOrder:Boolean = true;
      
      private static var scoreFormater:Function;
      
      private static var tables:Array;
      
      public var waiter:MMovieClip;
      
      public var layer:MScrollLayer;
      
      private var buttonsX:Dictionary = new Dictionary();
      
      public function RecordsRoom()
      {
         super();
      }
      
      public static function setup(param1:Boolean, param2:Function) : void
      {
         isDescOrder = param1;
         scoreFormater = param2;
      }
      
      public static function show() : void
      {
         submit("","");
      }
      
      public static function showScores(param1:uint, param2:String, param3:String = null, param4:String = null) : void
      {
         var _loc5_:SubmitDialogue = Lib.loadObject("scoresUI") as SubmitDialogue;
         _loc5_.scoreTxt.setText(param2);
         _loc5_.score = param1;
         _loc5_.androidLeaderboardID = param3;
         _loc5_.iOSLeaderboardID = param4;
         MStage.currentScene.addChild(_loc5_);
      }
      
      internal static function submit(param1:String, param2:String) : void
      {
         instance = null;
         showedPage = -1;
         tables = null;
         HiscoreManager._submitWebScore(param1,param2,onTable);
         MStage.showItSceneNow("recordsRoom");
      }
      
      private static function onTable(param1:Array) : void
      {
         var _loc4_:Array = null;
         tables = param1;
         if(!isDescOrder || scoreFormater != null)
         {
            for each(var _loc2_:Object in param1)
            {
               _loc4_ = _loc2_.scores;
               if(isDescOrder)
               {
                  _loc4_.reverse();
               }
               if(scoreFormater != null)
               {
                  for each(var _loc3_:Object in _loc4_)
                  {
                     _loc3_.score = scoreFormater(_loc3_.score);
                  }
               }
            }
         }
         if(instance)
         {
            instance.showDaily();
         }
      }
      
      override public function constructor() : void
      {
         var _loc1_:MButton = null;
         for each(var _loc2_:MDisplayObject in childrens)
         {
            if(_loc2_ is MButton)
            {
               _loc1_ = _loc2_ as MButton;
               buttonsX[_loc1_] = _loc1_.x;
            }
         }
      }
      
      override public function onHide() : void
      {
         instance = null;
      }
      
      override public function onShow() : void
      {
         instance = this;
         if(tables)
         {
            showDaily();
         }
      }
      
      public function showDaily() : void
      {
         showPage(0);
      }
      
      public function showOweral() : void
      {
         showPage(1);
      }
      
      private function showPage(param1:int) : void
      {
         var _loc2_:MButton = null;
         var _loc8_:Array = null;
         var _loc6_:MDisplayObject = null;
         var _loc3_:String = null;
         var _loc12_:Number = NaN;
         var _loc14_:int = 0;
         var _loc9_:Array = null;
         var _loc11_:Array = null;
         var _loc4_:int = 0;
         var _loc7_:Object = null;
         var _loc13_:MMovieClip = null;
         var _loc10_:MMovieClip = null;
         if(MButton.overedButton)
         {
            MButton.overedButton.onOut();
            MButton.overedButton = null;
         }
         if(tables && showedPage != param1)
         {
            if(waiter)
            {
               waiter.play();
            }
            for each(var _loc5_:MDisplayObject in childrens)
            {
               if(_loc5_ is MButton)
               {
                  _loc2_ = _loc5_ as MButton;
                  _loc2_.enabled = _loc2_.tag != param1;
               }
            }
            for each(_loc5_ in layer.childrens)
            {
               if(_loc5_ is MMovieClip)
               {
                  (_loc5_ as MMovieClip).play();
               }
            }
            if(!tables[param1])
            {
               MStage.closeCurrentScene();
               return;
            }
            _loc8_ = tables[param1].scores;
            if(!_loc8_)
            {
               MStage.closeCurrentScene();
               return;
            }
            _loc3_ = tables[param1].yourID;
            _loc12_ = 100;
            _loc14_ = 1;
            _loc9_ = (Settings.readPermanent("myRecords_" + param1,"") as String).split(",");
            if(_loc3_ && _loc9_.indexOf(_loc3_) < 0)
            {
               _loc9_.push(_loc3_);
            }
            _loc11_ = [];
            _loc4_ = 0;
            while(_loc4_ < _loc8_.length)
            {
               _loc7_ = _loc8_[_loc4_];
               _loc13_ = Lib.loadObject("recordLine") as MMovieClip;
               _loc13_.y = _loc12_;
               _loc10_ = _loc13_.getChildrenAt(0) as MMovieClip;
               (_loc10_.getChildrenByName("nm") as MTextField).setText(_loc7_.name);
               (_loc10_.getChildrenByName("score") as MTextField).setText(_loc7_.score);
               if(_loc14_ < 4)
               {
                  _loc10_.getChildrenByName("place").remove();
                  (_loc10_.getChildrenByName("star") as MSprite).frame = _loc14_ - 1;
                  _loc12_ += 10;
               }
               else
               {
                  _loc10_.getChildrenByName("star").remove();
                  (_loc10_.getChildrenByName("place") as MTextField).setText(_loc14_ + ".");
               }
               _loc14_++;
               _loc12_ += 40;
               layer.addChild(_loc13_);
               if(_loc9_.indexOf(_loc7_.id) < 0)
               {
                  _loc10_.getChildrenByName("you").remove();
               }
               else
               {
                  _loc11_.push(_loc7_.id);
                  if(_loc7_.id === _loc3_)
                  {
                     _loc6_ = _loc13_;
                  }
                  else
                  {
                     _loc10_.getChildrenByName("you").alpha = _loc10_.getChildrenByName("you").alpha * 0.33;
                  }
               }
               _loc4_++;
            }
            Settings.writePermanent("myRecords_" + param1,_loc11_.join(","));
            layer.fullArea.height = Math.max(_loc12_ + 100,480);
            if(_loc6_)
            {
               layer.scrollTo(_loc6_);
            }
            showedPage = param1;
         }
      }
      
      override public function update() : void
      {
         var _loc1_:MButton = null;
         if(showedPage >= 0)
         {
            for each(var _loc2_:MDisplayObject in childrens)
            {
               if(_loc2_ is MButton)
               {
                  _loc1_ = _loc2_ as MButton;
                  if(_loc1_.enabled)
                  {
                     _loc1_.alpha = 1;
                     _loc1_.xSpeed += (buttonsX[_loc1_] - _loc1_.x) / 10;
                     _loc1_.xSpeed *= 0.8;
                  }
                  else
                  {
                     _loc1_.alpha = 0.6;
                     _loc1_.xSpeed += (buttonsX[_loc1_] + 30 - _loc1_.x) / 10;
                     _loc1_.xSpeed *= 0.8;
                  }
               }
            }
         }
      }
   }
}

