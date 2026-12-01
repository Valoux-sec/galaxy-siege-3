package gameObjects.scenes
{
   import engine.Lib;
   import engine.MButton;
   import engine.MDisplayObject;
   import engine.MFillSprite;
   import engine.MScene;
   import engine.MSprite;
   import engine.MStage;
   import engine.achievements.MScrollLayer;
   import engine.achievements.MSelectionHighlighter;
   import engine.sound.Sounder;
   import engine.system.MLocale;
   import engine.system.stepTo;
   import engine.system.stepToR;
   import engine.tween.HideTween;
   import gameObjects.Background;
   import gameObjects.DescriptionFrame;
   import gameObjects.LevelSelector;
   
   public class MapScene extends MScene
   {
      
      private static const X_STEP:int = 210;
      
      private static const Y_STEP:int = 120;
      
      private static var delay:int;
      
      public static var going:Boolean;
      
      private static var shiftX:int;
      
      public static var selectedX:int;
      
      public static var selectedY:int;
      
      public var infoBtn:MButton;
      
      public var cancelBtn:MButton;
      
      public var okBtn:MButton;
      
      public var bg:Background;
      
      public var grid:MFillSprite;
      
      public var layer:MScrollLayer;
      
      public var descFrame:DescriptionFrame;
      
      public var selection:MSelectionHighlighter;
      
      private var ship:MSprite;
      
      private var needInit:Boolean;
      
      private var availableLevel:LevelSelector;
      
      private var currentLevel:LevelSelector;
      
      private var all:Array;
      
      public function MapScene()
      {
         super();
      }
      
      private static function setXY(param1:MDisplayObject, param2:int, param3:int) : void
      {
         Random.seed(GameplayScene.xyToSeed(param2 + shiftX,param3));
         var _loc4_:int = (Random.hash(param2 + shiftX + 1) % 280 + Random.hash(param2 + shiftX + 2) % 280 + Random.hash(param2 + shiftX) % 280) / 3 - 140;
         param1.x = 820 / 2 + param2 * 210 + Random.g() % 140 - 70;
         param1.y = 480 / 2 + param3 * 120 + _loc4_ + Random.g() % 40 - 20;
      }
      
      private function addPlanet(param1:int, param2:int) : void
      {
         var _loc7_:MSprite = null;
         var _loc5_:LevelSelector = null;
         var _loc3_:int = Random.hash(param1 + shiftX) * 3 % 5 - 2;
         Random.seed((param1 + shiftX) * 3 + param2 * 2375);
         if(param1 + shiftX == 0)
         {
            _loc3_ = 0;
         }
         var _loc4_:Boolean = _loc3_ == param2;
         var _loc6_:Boolean = false;
         _loc6_ = Math.abs(param1 + shiftX) > 127 || param1 + shiftX < 0 || Math.abs(param2 - _loc3_) > 1;
         if(!_loc6_ && !_loc4_)
         {
            if(param1 + shiftX < 2)
            {
               _loc6_ = true;
            }
            else
            {
               _loc6_ = (Random.g() & 0xFF) < 100;
            }
         }
         if(_loc6_)
         {
            if((Random.g() & 3) == 0)
            {
               _loc7_ = Lib.loadObject("mapItem") as MSprite;
               setXY(_loc7_,param1,param2);
               _loc7_.scale = 0.5 + Random.rnd() * 0.7;
               _loc7_.frame = Random.g() & 1;
               _loc7_.r = Random.rnd() - 0.5;
               layer.addChild(_loc7_);
            }
         }
         else
         {
            _loc5_ = Lib.loadObject("map_star") as LevelSelector;
            _loc5_.isMid = _loc4_;
            _loc5_.init(param1 + shiftX,param2);
            setXY(_loc5_,param1,param2);
            layer.addChild(_loc5_);
            _loc5_.callback = planetClick;
            all.push(_loc5_);
            if(param1 + shiftX == GameplayScene.currentLevelX && param2 == GameplayScene.currentLevelY)
            {
               currentLevel = _loc5_;
            }
            if(_loc5_.available && _loc5_.isMid)
            {
               availableLevel = _loc5_;
            }
         }
      }
      
      override public function constructor() : void
      {
         needInit = true;
      }
      
      override public function onShow() : void
      {
         going = false;
         bg.seed(5934);
         if(needInit)
         {
            needInit = false;
            shiftX = GameplayScene.currentLevelX;
            ship = layer.getChildrenByName("ship") as MSprite;
            rebuildMap();
            if(currentLevel.available)
            {
               describe(currentLevel);
            }
            else
            {
               describe(availableLevel);
            }
         }
      }
      
      public function go() : void
      {
         if(Math.abs(shiftX - selectedX) > 2)
         {
            shiftX = selectedX;
            layer.xSpeed = 0;
            layer.ySpeed = 0;
            rebuildMap();
            for each(var _loc2_:LevelSelector in all)
            {
               if(_loc2_.X == selectedX && _loc2_.Y == selectedY)
               {
                  describe(_loc2_);
                  break;
               }
            }
         }
         GameplayScene.currentLevelX = selectedX;
         GameplayScene.currentLevelY = selectedY;
         going = true;
         delay = 100;
         ship.xSpeed = 1;
         ship.visible = true;
         var _loc1_:Number = ship.x_Global;
         if(_loc1_ < 0)
         {
            ship.x -= _loc1_ + 15;
         }
         if(_loc1_ > 750)
         {
            ship.x -= _loc1_ - 765;
            ship.xSpeed = -1;
            ship.r = 3.141592653589793;
         }
         HideTween.hideIt(infoBtn);
         HideTween.hideIt(cancelBtn);
         HideTween.hideIt(okBtn);
         Sounder.snd(27);
      }
      
      private function planetClick() : void
      {
         if(going)
         {
            return;
         }
         describe(MButton.clickedButton as LevelSelector);
      }
      
      private function describe(param1:LevelSelector) : void
      {
         var _loc2_:String = null;
         if(param1)
         {
            selectedX = param1.X;
            selectedY = param1.Y;
            layer.scrollTo(param1);
            selection.select(param1.planet);
            if(param1.isCompleted())
            {
               _loc2_ = MLocale.g("COMPLETED");
               descFrame.txt1.colR = 0;
               descFrame.txt1.colG = 1;
               descFrame.txt1.colB = 0;
            }
            else
            {
               _loc2_ = MLocale.g("DANGER") + " " + param1.level;
               descFrame.txt1.colR = 1;
               descFrame.txt1.colG = 0.2;
               descFrame.txt1.colB = 0.2;
            }
            _loc2_ += "\n\n" + MLocale.g("G_PLACE") + " " + (param1.X + 143) + ":" + (param1.Y + 157);
            descFrame.show(param1.name,_loc2_);
            okBtn.visible = param1.available;
            infoBtn.visible = !param1.isCompleted();
         }
         else
         {
            infoBtn.visible = false;
            okBtn.visible = false;
            selectedX = --2147483648;
            descFrame.hide();
         }
         cancelBtn.visible = false;
         if(shiftX != 0)
         {
            cancelBtn.visible = true;
         }
         else if(!currentLevel || !currentLevel.isCompleted())
         {
            cancelBtn.visible = true;
         }
      }
      
      public function details() : void
      {
         PlanetDetails.lX = selectedX;
         PlanetDetails.lY = selectedY;
         MStage.showItSceneNow("details");
      }
      
      private function isWayPresent(param1:LevelSelector, param2:LevelSelector) : Boolean
      {
         if(param1.level == param2.level)
         {
            if(Math.abs(param1.Y - param2.Y) == 1)
            {
               return true;
            }
         }
         else if(param1.isMid && param2.isMid)
         {
            if(Math.abs(param1.X - param2.X) == 1)
            {
               return true;
            }
         }
         return false;
      }
      
      private function rebuildMap() : void
      {
         var _loc9_:MDisplayObject = null;
         var _loc7_:int = 0;
         var _loc5_:int = 0;
         var _loc6_:int = 0;
         var _loc10_:LevelSelector = null;
         var _loc8_:MFillSprite = null;
         var _loc2_:Number = NaN;
         var _loc3_:Number = NaN;
         all = [];
         currentLevel = null;
         var _loc4_:Number = 0;
         while(layer.childrens.length > 0)
         {
            _loc9_ = layer.childrens[0];
            if(_loc9_ is MFillSprite)
            {
               _loc4_ = (_loc9_ as MFillSprite).x_shift;
            }
            if(_loc9_ == ship)
            {
               break;
            }
            _loc9_.remove();
         }
         _loc7_ = -2;
         while(_loc7_ <= 2)
         {
            _loc5_ = -4;
            while(_loc5_ <= 4)
            {
               addPlanet(_loc5_,_loc7_);
               _loc5_++;
            }
            _loc7_++;
         }
         for each(var _loc1_:LevelSelector in all)
         {
            _loc1_.title.x += _loc1_.x;
            _loc1_.title.y += _loc1_.y;
            layer.addChild(_loc1_.title);
         }
         _loc5_ = all.length - 1;
         while(_loc5_ >= 0)
         {
            _loc1_ = all[_loc5_];
            _loc6_ = _loc5_ - 1;
            while(_loc6_ >= 0)
            {
               _loc10_ = all[_loc6_];
               if(isWayPresent(_loc1_,_loc10_))
               {
                  _loc8_ = Lib.loadObject("map_link") as MFillSprite;
                  _loc8_.x = (_loc10_.x + _loc1_.x) / 2;
                  _loc8_.y = (_loc10_.y + _loc1_.y) / 2;
                  _loc2_ = _loc10_.x - _loc1_.x;
                  _loc3_ = _loc10_.y - _loc1_.y;
                  _loc8_.r = Math.atan2(_loc3_,_loc2_);
                  _loc8_.x_shift = _loc4_;
                  _loc8_.scaleX = (Math.sqrt(_loc2_ * _loc2_ + _loc3_ * _loc3_) - 50 * _loc1_.planet.scale - 50 * _loc10_.planet.scale) / 64;
                  _loc8_.x_repeat = _loc8_.scaleX;
                  layer.addChildAt(_loc8_,0);
               }
               _loc6_--;
            }
            _loc5_--;
         }
         if(currentLevel)
         {
            ship.x = currentLevel.x - 50;
            ship.y = currentLevel.y;
            ship.visible = true;
         }
         else
         {
            ship.visible = false;
         }
         layer.addChild(ship);
      }
      
      public function cancel() : void
      {
         if(shiftX != GameplayScene.currentLevelX)
         {
            shiftX = GameplayScene.currentLevelX;
            layer.xSpeed = 0;
            layer.ySpeed = 0;
            rebuildMap();
            describe(currentLevel);
         }
         else
         {
            MStage.closeCurrentScene();
         }
      }
      
      override public function update() : void
      {
         var _loc1_:Number = NaN;
         var _loc2_:Number = NaN;
         var _loc4_:Boolean = false;
         if(going)
         {
            MStage.scrollX = 0;
            MStage.scrollY = 0;
            _loc1_ = selection.selectedObject.parent.x - ship.x;
            _loc2_ = selection.selectedObject.parent.y - ship.y;
            ship.r = stepToR(ship.r,Math.atan2(_loc2_,_loc1_),0.035);
            if(_loc1_ * _loc1_ + _loc2_ * _loc2_ > 15000)
            {
               ship.xSpeed = stepTo(ship.xSpeed,Math.cos(ship.r) * 5,0.6);
               ship.ySpeed = stepTo(ship.ySpeed,Math.sin(ship.r) * 5,0.6);
               ship.xSpeed *= 0.86;
               ship.ySpeed *= 0.86;
            }
            else
            {
               ship.xSpeed *= 0.97;
               ship.ySpeed *= 0.97;
               delay = delay - 1;
            }
            if(delay == 0)
            {
               MStage.closeCurrentScene();
            }
            return;
         }
         GameplayScene.xSpeed = layer.xSpeed * 5;
         GameplayScene.ySpeed = layer.ySpeed * 5;
         grid.x_shift += layer.xSpeed / -128;
         grid.y_shift += layer.ySpeed / -128;
         var _loc5_:Boolean = false;
         while(shiftX < 127 - 1 && layer.x < -210)
         {
            layer.x += 210;
            shiftX = shiftX + 1;
            _loc5_ = true;
         }
         while(shiftX > 0 && layer.x > 210)
         {
            layer.x -= 210;
            shiftX = shiftX - 1;
            _loc5_ = true;
         }
         if(_loc5_)
         {
            if(shiftX != 0)
            {
               cancelBtn.visible = true;
            }
            _loc4_ = layer.scrolling;
            rebuildMap();
            selection.select(null);
            layer.scrollTo(null);
            for each(var _loc3_:LevelSelector in all)
            {
               if(_loc3_.X == selectedX && _loc3_.Y == selectedY)
               {
                  selection.select(_loc3_.planet);
                  if(_loc4_)
                  {
                     layer.scrollTo(_loc3_);
                  }
                  break;
               }
            }
         }
      }
   }
}

