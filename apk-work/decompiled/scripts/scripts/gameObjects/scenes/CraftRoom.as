package gameObjects.scenes
{
   import engine.FlyText;
   import engine.Lib;
   import engine.MButton;
   import engine.MDisplayObject;
   import engine.MDisplayObjectContainer;
   import engine.MMovieClip;
   import engine.MScene;
   import engine.MSprite;
   import engine.MStage;
   import engine.MTextField;
   import engine.sound.Sounder;
   import engine.system.MLocale;
   import engine.system.Settings;
   import engine.system.stepTo;
   import flash.geom.Point;
   import gameObjects.Acceptor;
   import gameObjects.Background;
   import gameObjects.DescriptionFrame;
   import gameObjects.Gun;
   import gameObjects.Module;
   import gameObjects.ShopItem;
   
   public class CraftRoom extends MScene
   {
      
      private static var circle:MDisplayObjectContainer;
      
      private static var container:MDisplayObjectContainer;
      
      private static var showerR:int;
      
      private static var showerG:int;
      
      private static var showerB:int;
      
      private static var time:int;
      
      private static var p:Point = new Point();
      
      public var bg:Background;
      
      public var t1:MMovieClip;
      
      public var t2:MMovieClip;
      
      public var platform:MMovieClip;
      
      public var lh:MMovieClip;
      
      public var rh:MMovieClip;
      
      public var crystallsR:MTextField;
      
      public var crystallsG:MTextField;
      
      public var crystallsB:MTextField;
      
      public var crystallsRa:MTextField;
      
      public var crystallsGa:MTextField;
      
      public var crystallsBa:MTextField;
      
      public var defaultAcceptor:Acceptor;
      
      public var ingeners:MTextField;
      
      public var descFrame:DescriptionFrame;
      
      public var message:MTextField;
      
      private var R:int;
      
      private var G:int;
      
      private var B:int;
      
      private var ray1:MSprite;
      
      private var ray2:MSprite;
      
      private var flash1:MSprite;
      
      private var flash2:MSprite;
      
      public var enginersAlert:MMovieClip;
      
      private var currentModule:Module;
      
      private var playing:Boolean;
      
      private var phase:int;
      
      private var tnt:Number;
      
      private var pow:Number;
      
      public function CraftRoom()
      {
         super();
      }
      
      override public function onShow() : void
      {
         Galaxy.recreateFriendsColors();
         showerB = -1;
         bg.seed(234098);
         lh = platform.getChildrenByName("lh") as MMovieClip;
         rh = platform.getChildrenByName("rh") as MMovieClip;
         Gun.lockAll = true;
         ray1 = platform.getChildrenByNameRecursive("ray1") as MSprite;
         ray2 = platform.getChildrenByNameRecursive("ray2") as MSprite;
         circle = platform.getChildrenByName("circle") as MDisplayObjectContainer;
         container = platform.getChildrenByName("container") as MDisplayObjectContainer;
         message = platform.getChildrenByName("message") as MTextField;
         flash1 = platform.getChildrenByName("flash1") as MSprite;
         flash2 = platform.getChildrenByName("flash2") as MSprite;
         R = 0;
         G = 0;
         B = 0;
         stop();
         updateModule();
      }
      
      public function stop() : void
      {
         playing = false;
         lh.stopRecursive();
         rh.stopRecursive();
         t1.stop();
         t2.stop();
         flash1.scale = 0;
         flash2.scale = 0;
      }
      
      private function canIncrease(param1:int) : Boolean
      {
         if(param1 == 0)
         {
            return true;
         }
         var _loc2_:Boolean = Math.max(1,R) + Math.max(1,G) + Math.max(1,B) < Hangar.enginersCount;
         if(!_loc2_)
         {
            enginersAlert.play();
         }
         return _loc2_;
      }
      
      public function addR() : void
      {
         if(canIncrease(R))
         {
            var _loc1_:GameplayScene = GameplayScene;
            if(gameObjects.scenes.GameplayScene._ccR / -3 - 9 > R)
            {
               R = R + 1;
               MStage.currentScene.addChild(Lib.loadObject("animR"));
               var _temp_2:* = crystallsR;
               var _loc2_:GameplayScene = GameplayScene;
               _temp_2.setText("x" + (gameObjects.scenes.GameplayScene._ccR / -3 - 9 - R));
            }
            else
            {
               ShopItem.showNoEnoughtCrystals();
            }
         }
      }
      
      public function addG() : void
      {
         if(canIncrease(G))
         {
            var _loc1_:GameplayScene = GameplayScene;
            if(gameObjects.scenes.GameplayScene._ccG / -5 - 9 > G)
            {
               G = G + 1;
               MStage.currentScene.addChild(Lib.loadObject("animG"));
               var _temp_2:* = crystallsG;
               var _loc2_:GameplayScene = GameplayScene;
               _temp_2.setText("x" + (gameObjects.scenes.GameplayScene._ccG / -5 - 9 - G));
            }
            else
            {
               ShopItem.showNoEnoughtCrystals();
            }
         }
      }
      
      public function addB() : void
      {
         if(canIncrease(B))
         {
            var _loc1_:GameplayScene = GameplayScene;
            if(gameObjects.scenes.GameplayScene._ccB / -5 - 9 > B)
            {
               B = B + 1;
               MStage.currentScene.addChild(Lib.loadObject("animB"));
               var _temp_2:* = crystallsB;
               var _loc2_:GameplayScene = GameplayScene;
               _temp_2.setText("x" + (gameObjects.scenes.GameplayScene._ccB / -5 - 9 - B));
            }
            else
            {
               ShopItem.showNoEnoughtCrystals();
            }
         }
      }
      
      public function removeR() : void
      {
         if(R > 1)
         {
            R = R - 1;
            MStage.currentScene.addChild(Lib.loadObject("animRr"));
            updateModule();
         }
      }
      
      public function removeG() : void
      {
         if(G > 1)
         {
            G = G - 1;
            MStage.currentScene.addChild(Lib.loadObject("animGr"));
            updateModule();
         }
      }
      
      public function removeB() : void
      {
         if(B > 1)
         {
            B = B - 1;
            MStage.currentScene.addChild(Lib.loadObject("animBr"));
            updateModule();
         }
      }
      
      public function reset() : void
      {
         R = 0;
         G = 0;
         B = 0;
         updateModule();
      }
      
      private function getErrorMessage() : String
      {
         if(R <= 0)
         {
            return "NEED_RC";
         }
         if(G <= 0)
         {
            return "NEED_GC";
         }
         if(B <= 0)
         {
            return "NEED_BC";
         }
         return null;
      }
      
      public function updateModule() : void
      {
         if(showerB == B && showerG == G && showerR == R)
         {
            return;
         }
         showerB = B;
         showerG = G;
         showerR = R;
         ingeners.setText(MLocale.g("INGENERS") + " " + (R + G + B) + "/" + Hangar.enginersCount);
         crystallsRa.setText("x" + R);
         crystallsGa.setText("x" + G);
         crystallsBa.setText("x" + B);
         var _temp_6:* = crystallsR;
         var _loc3_:GameplayScene = GameplayScene;
         _temp_6.setText("x" + (gameObjects.scenes.GameplayScene._ccR / -3 - 9 - R));
         var _temp_7:* = crystallsG;
         var _loc4_:GameplayScene = GameplayScene;
         _temp_7.setText("x" + (gameObjects.scenes.GameplayScene._ccG / -5 - 9 - G));
         var _temp_8:* = crystallsB;
         var _loc5_:GameplayScene = GameplayScene;
         _temp_8.setText("x" + (gameObjects.scenes.GameplayScene._ccB / -5 - 9 - B));
         while(container.childrens.length > 0)
         {
            container.getChildrenAt(0).remove();
         }
         circle.visible = false;
         var _loc1_:String = getErrorMessage();
         if(_loc1_)
         {
            setMessage(_loc1_);
            return;
         }
         message.visible = false;
         var _loc2_:Module = Module.getNew(50,R + G + B - 2,0,0,R + 1,95 + 25 * G,B,5 + (R + G + B) * 2,(R + G + B) * 4);
         currentModule = _loc2_;
         currentModule.alpha = 0.5;
         descFrame.show(_loc2_.getTitle(),_loc2_.getDescText());
         container.addChild(_loc2_);
         circle.visible = true;
         circle.scale = _loc2_.range / 125;
      }
      
      private function disableAllButtons() : void
      {
         for each(var _loc1_:MDisplayObject in childrens)
         {
            if(_loc1_ is MButton)
            {
               (_loc1_ as MButton).disable();
            }
         }
      }
      
      private function denableAllButtons() : void
      {
         for each(var _loc1_:MDisplayObject in childrens)
         {
            if(_loc1_ is MButton)
            {
               (_loc1_ as MButton).enable();
            }
         }
      }
      
      private function setMessage(param1:String) : void
      {
         descFrame.hide();
         message.visible = true;
         message.setText(MLocale.g(param1));
      }
      
      override public function update() : void
      {
         var _loc1_:String = null;
         var _loc5_:Number = NaN;
         var _loc4_:Number = NaN;
         var _loc6_:Number = NaN;
         var _loc7_:Number = NaN;
         var _loc2_:Number = NaN;
         var _loc3_:Number = NaN;
         var _loc8_:Number = NaN;
         if(playing)
         {
            if(Math.random() > 0.98)
            {
               t1.isPlaying = !t1.isPlaying;
            }
            if(Math.random() > 0.98)
            {
               t2.isPlaying = !t2.isPlaying;
            }
            if(currentModule.alpha >= 1)
            {
               phase = phase + 1;
               if(phase > 60)
               {
                  if(tnt > 0)
                  {
                     tnt = stepTo(tnt,0,0.01);
                  }
                  else if(phase > 200)
                  {
                     currentModule.x = currentModule.x_Global;
                     currentModule.y = currentModule.y_Global;
                     MStage.currentScene.addChild(currentModule);
                     defaultAcceptor.accept(currentModule);
                     currentModule.xSpeed = 30;
                     currentModule.ySpeed = Math.random() * 30 - 15;
                     stop();
                     denableAllButtons();
                     GameplayScene.crystalsR -= R;
                     GameplayScene.crystalsG -= G;
                     GameplayScene.crystalsB -= B;
                     Hangar.save();
                     Hangar.currentHangar.needReloadStore = true;
                     _loc1_ = Settings.read("playerStore","");
                     if(_loc1_)
                     {
                        _loc1_ += "#";
                     }
                     _loc1_ += currentModule.save();
                     Settings.write("playerStore",_loc1_);
                     reset();
                     currentModule = null;
                     return;
                  }
               }
            }
            else if(tnt < 1)
            {
               tnt = stepTo(tnt,1,0.01);
            }
            else
            {
               currentModule.alpha += 0.01;
            }
            if(phase < 60)
            {
               pow = stepTo(pow,1,0.02);
               ray1.midY = (-2 + Math.random() * 4) * tnt;
               ray1.midX = (-2 + Math.random() * 4) * tnt;
               ray2.midY = (-2 + Math.random() * 4) * tnt;
               ray2.midX = (-2 + Math.random() * 4) * tnt;
            }
            else
            {
               lh.stopRecursive();
               rh.stopRecursive();
               pow = stepTo(pow,0,0.02);
            }
            currentModule.x = (-2 + Math.random() * 4) * ray1.scaleY;
            currentModule.y = (-2 + Math.random() * 4) * ray1.scaleY;
            currentModule.tint = tnt + 0.1;
            currentModule.gun.tint = currentModule.tint;
            currentModule.bar.tint = currentModule.tint;
            if(Math.random() > 0.5)
            {
               ray1.scaleY = pow;
            }
            else
            {
               ray1.scaleY = -pow;
            }
            if(Math.random() > 0.5)
            {
               ray2.scaleY = pow;
            }
            else
            {
               ray2.scaleY = -pow;
            }
            flash1.r = Math.random() * 6.283185307179586;
            flash2.r = Math.random() * 6.283185307179586;
            flash1.scale = pow;
            flash2.scale = pow;
            time = time + 1;
            if((time & 0x0F) == 1)
            {
               Sounder.snd(28,pow);
            }
            _loc5_ = container.y_Global - 25;
            _loc4_ = container.x_Global - 25;
            _loc6_ = Math.sin(ray1.r_Global) * 2;
            _loc7_ = Math.cos(ray1.r_Global) * 2;
            _loc2_ = ray1.x_Global;
            _loc3_ = ray1.y_Global;
            while(_loc2_ < _loc4_ || _loc3_ < _loc5_)
            {
               _loc2_ += _loc7_;
               _loc3_ += _loc6_;
            }
            flash1.x = _loc2_ - platform.x_Global;
            flash1.y = _loc3_ - platform.y_Global;
            _loc4_ = container.x_Global + 25;
            _loc6_ = Math.sin(ray2.r_Global) * 2;
            _loc7_ = Math.cos(ray2.r_Global) * 2;
            _loc2_ = ray2.x_Global;
            _loc3_ = ray2.y_Global;
            while(_loc2_ > _loc4_ || _loc3_ < _loc5_)
            {
               _loc2_ += _loc7_;
               _loc3_ += _loc6_;
            }
            flash2.x = _loc2_ - platform.x_Global;
            flash2.y = _loc3_ - platform.y_Global;
            p.x = flash1.x_Global - ray1.x_Global;
            p.y = flash1.y_Global - ray1.y_Global;
            _loc8_ = p.length;
            ray1.scaleX = _loc8_ / 100;
            ray1.midX = ray1.scaleX * 64;
            p.x = flash2.x_Global - ray2.x_Global;
            p.y = flash2.y_Global - ray2.y_Global;
            _loc8_ = p.length;
            ray2.scaleX = _loc8_ / 100;
            ray2.midX = ray2.scaleX * 64;
         }
      }
      
      public function go() : void
      {
         var _loc1_:String = getErrorMessage();
         if(_loc1_)
         {
            FlyText.flyText(MLocale.g(_loc1_),MButton.clickedButton.x,MButton.clickedButton.y - 30);
            return;
         }
         disableAllButtons();
         phase = 0;
         tnt = 0;
         pow = 0;
         playing = true;
         lh.playRecursive();
         rh.playRecursive();
      }
   }
}

