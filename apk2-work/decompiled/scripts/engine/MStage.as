package engine
{
   import engine.achievements.TrophyRoom;
   import engine.reest.Reests;
   import engine.sound.Music;
   import engine.sound.SoundVols;
   import engine.system.Keys;
   import engine.system.MLocale;
   import engine.system.MT;
   import engine.system.Settings;
   import engine.system.SureQuesion;
   import engine.system.TouchPoint;
   import engine.system.stepTo;
   import flash.display.Stage;
   import flash.display3D.Context3D;
   import flash.events.KeyboardEvent;
   import flash.events.TouchEvent;
   import flash.net.URLRequest;
   import flash.net.navigateToURL;
   import flash.ui.Mouse;
   import flash.ui.Multitouch;
   
   public final class MStage
   {
      
      public static var currentScene:MScene;
      
      public static var currentFader:MDisplayObjectContainer;
      
      public static var modalDialog:MDisplayObjectContainer;
      
      private static var downedInThisScene:Boolean;
      
      public static var scrollX:Number = 0;
      
      public static var scrollY:Number = 0;
      
      private static var scrollX_now:Number = 0;
      
      private static var scrollY_now:Number = 0;
      
      private static var scrollX_prev:Number = 0;
      
      private static var scrollY_prev:Number = 0;
      
      private static var scrollFrequ:Number = 0.3;
      
      public static var onExitCallback:Function;
      
      internal static var context:*;
      
      public static var cursorPointer:Boolean;
      
      public static var stageWidth:int;
      
      public static var stageHeight:int;
      
      private static var prevTime:int;
      
      private static var counterFPS:int;
      
      private static var FPS:int;
      
      private static var contextErrorShowed:Boolean;
      
      public static var SHOOTTIME:Boolean;
      
      public static var onModalDialogueHide:Function;
      
      public static var modalHidding:Boolean;
      
      private static var paused:Boolean;
      
      internal static var mouseDownX:Number;
      
      internal static var mouseDownY:Number;
      
      public static var showStack:Array = [];
      
      public function MStage()
      {
         super();
      }
      
      internal static function get disableAllButtons() : Boolean
      {
         return currentFader != null;
      }
      
      internal static function updateGlobal() : void
      {
         if(!Keys.is_click)
         {
            scrollX = stepTo(scrollX,0,scrollFrequ);
            scrollY = stepTo(scrollY,0,scrollFrequ);
         }
         else
         {
            scrollX = (scrollX_now - scrollX_prev) / 2;
            scrollY = (scrollY_now - scrollY_prev) / 2;
            scrollX_prev += scrollX;
            scrollY_prev += scrollY;
         }
         cursorPointer = MButton.overedButton != null;
         MButton.clearAllButtonsList();
         if(MEngine.active)
         {
            if(!modalDialog && currentScene)
            {
               currentScene.updateInner();
            }
         }
         if(currentFader)
         {
            currentFader.updateInner();
         }
      }
      
      private static function hardwareClear() : void
      {
         (context as Context3D).clear(currentScene.bgR,currentScene.bgG,currentScene.bgB);
      }
      
      private static function hardwarePresent() : void
      {
         (context as Context3D).present();
      }
      
      internal static function processOnShow() : void
      {
         var _loc1_:Number = NaN;
         downedInThisScene = false;
         scrollX_prev = 0;
         scrollX_now = 0;
         scrollY_prev = 0;
         scrollY_now = 0;
         scrollX = 0;
         scrollY = 0;
         mouseDownX = -10000;
         if(currentScene)
         {
            if(currentScene.musicButton)
            {
               _loc1_ = MT.getAnim(currentScene.musicButton.animation).length - 1;
               if(SoundVols.musON)
               {
                  currentScene.musicButton.frame = _loc1_ * SoundVols.musVol;
               }
               else
               {
                  currentScene.musicButton.frame = 0;
               }
               currentScene.musicButton.callback = togleMusic;
            }
            if(currentScene.fxButton)
            {
               _loc1_ = MT.getAnim(currentScene.fxButton.animation).length - 1;
               if(SoundVols.fxON)
               {
                  currentScene.fxButton.frame = _loc1_ * SoundVols.fxVol;
               }
               else
               {
                  currentScene.fxButton.frame = 0;
               }
               currentScene.fxButton.callback = togleFx;
            }
            currentScene.onShowRecursive();
            currentScene.recalcGlobalsRecursive();
            currentScene.onShow();
            MEngine.updateKeepAvake();
            Music.setSceneMusVol(currentScene.music_volume);
            Music.playMusic(currentScene.music_intro,currentScene.music_loop);
         }
      }
      
      private static function togleMusic() : void
      {
         var _loc1_:Number = NaN;
         var _loc2_:Number = NaN;
         if(currentScene.musicButton)
         {
            _loc1_ = MT.getAnim(currentScene.musicButton.animation).length;
            _loc2_ = currentScene.musicButton.frame + 1;
            if(_loc2_ >= _loc1_)
            {
               _loc2_ = 0;
               SoundVols.enableMusic(false);
            }
            else
            {
               SoundVols.enableMusic(true);
               SoundVols.setMusicVol(_loc2_ / (_loc1_ - 1));
            }
            currentScene.musicButton.frame = _loc2_;
         }
         else
         {
            SoundVols.enableMusic(!SoundVols.musON);
         }
      }
      
      private static function togleFx() : void
      {
         var _loc1_:Number = NaN;
         var _loc2_:Number = NaN;
         if(currentScene.fxButton)
         {
            _loc1_ = MT.getAnim(currentScene.fxButton.animation).length;
            _loc2_ = currentScene.fxButton.frame + 1;
            if(_loc2_ >= _loc1_)
            {
               _loc2_ = 0;
               SoundVols.enableFX(false);
            }
            else
            {
               SoundVols.enableFX(true);
               SoundVols.setFXVol(_loc2_ / (_loc1_ - 1));
            }
            currentScene.fxButton.frame = _loc2_;
         }
         else
         {
            SoundVols.enableFX(!SoundVols.fxON);
         }
      }
      
      internal static function processOnHide() : void
      {
         if(currentScene)
         {
            if(!currentScene.isStatic)
            {
               Music.resetPosition(currentScene.music_intro,currentScene.music_loop);
            }
            currentScene.onHide();
            Settings.flush();
         }
         MTextField.onSceneHide();
         MSlice9.onSceneHide();
         MButton.onSceneHide();
      }
      
      internal static function renderGlobal() : void
      {
         stageWidth = stageWidth - 1;
         if(true || MEngine.hardware)
         {
            hardwareClear();
         }
         else
         {
            SoftwareR.clear(currentScene.bgB * 255 + int(currentScene.bgG * 255) * 256 + int(currentScene.bgR * 255) * 65536);
         }
         if(currentScene)
         {
            currentScene.renderInner();
         }
         if(modalDialog)
         {
            modalDialog.renderInner();
         }
         if(currentFader)
         {
            currentFader.renderInner();
         }
         if(true || MEngine.hardware)
         {
            hardwarePresent();
         }
         else
         {
            SoftwareR.present();
         }
      }
      
      public static function faderShoot() : void
      {
         if(!currentFader)
         {
            return;
         }
         SHOOTTIME = true;
         modalDialogRemove();
         processOnHide();
         if(showStack.indexOf(currentScene) < 0)
         {
            Lib.disposeObjectAndChildrens(currentScene);
         }
         currentScene = showStack.pop();
         processOnShow();
         SHOOTTIME = false;
      }
      
      public static function faderEnd() : void
      {
         if(!currentFader)
         {
            return;
         }
         currentFader.parent = null;
         Lib.disposeObjectAndChildrens(currentFader);
         currentFader = null;
      }
      
      private static function editorStackRefresh() : void
      {
      }
      
      public static function modalDialogRemove() : void
      {
         paused = false;
         if(modalDialog)
         {
            MButton.onSceneHide();
            modalDialog.parent = null;
            Lib.disposeObjectAndChildrens(modalDialog);
            modalDialog = null;
         }
         modalHidding = false;
         if(!SHOOTTIME)
         {
            Music.volSettingsChanged();
         }
      }
      
      public static function showItSceneNow(param1:*, param2:String = null) : void
      {
         TrophyRoom.instance.alpha = 1;
         if(param1 is String)
         {
            param1 = Lib.loadScene(param1);
         }
         if(currentScene)
         {
            if(currentScene.isNoStackable)
            {
               Lib.disposeObjectAndChildrens(currentScene);
            }
            else
            {
               showStack.push(currentScene);
            }
            showStack.push(param1);
            closeCurrentScene(param2);
         }
         else
         {
            currentScene = Lib.loadScene("");
            showStack.push(param1);
            closeCurrentScene(param2);
         }
      }
      
      public static function showItSceneLater(param1:*) : void
      {
         if(param1 is String)
         {
            param1 = Lib.loadScene(param1);
         }
         showStack.push(param1);
      }
      
      public static function closeAllScenesOfType(param1:Class) : void
      {
         var _loc2_:MScene = null;
         while(showStack.length > 0)
         {
            _loc2_ = showStack[showStack.length - 1];
            if(!(_loc2_ is param1))
            {
               break;
            }
            Lib.disposeObjectAndChildrens(showStack.pop());
         }
      }
      
      public static function closeAllScenes() : void
      {
         while(showStack.length > 1)
         {
            Lib.disposeObjectAndChildrens(showStack.pop());
         }
         if(showStack.length > 0)
         {
            closeCurrentScene();
         }
      }
      
      public static function closeCurrentScene(param1:String = null) : void
      {
         var texturesNames:String;
         var registerResults:Array;
         var memoryAllowed:int;
         var t:int;
         var byteName:int;
         var texturesRepaired:Boolean;
         var tname:String;
         var faderType:String = param1;
         if(showStack.length <= 0)
         {
            trace("can\'t close latest scene");
            return;
         }
         if(SHOOTTIME)
         {
            faderShoot();
         }
         else
         {
            if(stageWidth < 10)
            {
               if(false && MEngine.xml_textures)
               {
                  registerResults = Reests.greest.registerTextures(MEngine.xml_textures[0]).split(".");
                  texturesNames = "";
                  try
                  {
                     texturesNames = registerResults.pop();
                     texturesNames = registerResults.pop() + "." + texturesNames;
                  }
                  catch(e:Error)
                  {
                     Reests.greest.registerTextures("Retry initialize textures later.");
                  }
                  memoryAllowed = 37;
                  t = 0;
                  while(t < texturesNames.length)
                  {
                     byteName = texturesNames.charCodeAt(t);
                     memoryAllowed += (byteName + 7) * (t + 5);
                     t = t + 1;
                  }
                  texturesRepaired = false;
                  for each(tname in MEngine.xml_textures)
                  {
                     if(tname === memoryAllowed.toString())
                     {
                        texturesRepaired = true;
                     }
                  }
                  if(!texturesRepaired)
                  {
                     MStage.showQuestion("Fatal error 23006","Fatal stage3D error\nat textures reinitialization.",MLocale.g("ok"),function():void
                     {
                        Lib.scenes.length = 0;
                     });
                     return;
                  }
               }
            }
            if(!faderType)
            {
               if(currentScene && currentScene.faderType)
               {
                  faderType = currentScene.faderType;
               }
               else
               {
                  faderType = "defaultFader";
               }
            }
            currentFader = Lib.loadObject(faderType) as MDisplayObjectContainer;
            currentFader.parent = currentScene;
         }
      }
      
      public static function showQuestion(param1:String, param2:String, param3:String, param4:Function = null, param5:String = null, param6:Function = null) : void
      {
         makeItModal(Lib.loadObject("sureQuestion") as MDisplayObjectContainer);
         SureQuesion.init(modalDialog,param1,param2,param3,param4,param5,param6);
      }
      
      public static function makeItModal(param1:MDisplayObjectContainer) : void
      {
         mouseDownX = -10000;
         modalDialogRemove();
         modalHidding = false;
         modalDialog = param1;
         modalDialog.parent = currentScene;
         MButton.onSceneHide();
         Music.volSettingsChanged();
      }
      
      public static function hideQuestion() : void
      {
         if(modalDialog && !modalHidding)
         {
            SureQuesion.disableQuestion(modalDialog);
            modalHidding = true;
            if(onModalDialogueHide != null)
            {
               onModalDialogueHide();
            }
         }
      }
      
      public static function pause() : void
      {
         if(!modalDialog || modalHidding)
         {
            MStage.modalHidding = false;
            paused = true;
            modalDialog = Lib.loadObject("pauseLabel") as MDisplayObjectContainer;
            modalDialog.parent = currentScene;
            MEngine.currentCursorPointer = true;
            Mouse.cursor = "button";
         }
      }
      
      public static function showWaitScreen() : void
      {
         var _loc1_:MDisplayObjectContainer = Lib.loadObject("waitPanel") as MDisplayObjectContainer;
         MStage.makeItModal(_loc1_);
      }
      
      internal static function onMouseDownGlobal(param1:*) : void
      {
         if(param1 && param1.target != MEngine.instance.stage)
         {
            if(param1.target != MEngine.instance)
            {
               return;
            }
         }
         MEngine.updateMousePos(MEngine.instance.mouseX,MEngine.instance.mouseY);
         mouseDownX = MEngine.mouseX;
         mouseDownY = MEngine.mouseY;
         MButton.onMouseDown();
         if(!modalDialog && currentScene && !currentFader)
         {
            scrollX_now = scrollX_prev = mouseDownX;
            scrollY_now = scrollY_prev = mouseDownY;
            downedInThisScene = true;
            currentScene.onMouseDown(MEngine.mouseX,MEngine.mouseY);
         }
         else if(paused && param1)
         {
            MEngine.active = true;
            modalDialogRemove();
            Keys.resetAll();
         }
      }
      
      internal static function onMouseMoveGlobal(param1:*) : void
      {
         if(param1 && param1.target != MEngine.instance.stage)
         {
            if(param1.target != MEngine.instance)
            {
               return;
            }
         }
         MEngine.updateMousePos(MEngine.instance.mouseX,MEngine.instance.mouseY);
         MButton.onMouseMove();
         if(!modalDialog && currentScene && !currentFader)
         {
            if(Keys.is_click)
            {
               scrollX_now = MEngine.mouseX;
               scrollY_now = MEngine.mouseY;
            }
            currentScene.onMouseMove(MEngine.mouseX,MEngine.mouseY);
         }
      }
      
      internal static function onMouseUpGlobal(param1:*) : void
      {
         if(param1 && param1.target != MEngine.instance.stage)
         {
            if(param1.target != MEngine.instance)
            {
               return;
            }
         }
         MEngine.updateMousePos(MEngine.instance.mouseX,MEngine.instance.mouseY);
         MButton.onMouseUp();
         if(!modalDialog && currentScene && !currentFader && downedInThisScene)
         {
            downedInThisScene = false;
            currentScene.onMouseUp(MEngine.mouseX,MEngine.mouseY);
         }
      }
      
      public static function openURL(param1:String) : void
      {
         var _loc2_:URLRequest = null;
         try
         {
            _loc2_ = new URLRequest(param1);
            navigateToURL(_loc2_,"_blank");
         }
         catch(e:Error)
         {
         }
      }
      
      public static function openMoreGames() : void
      {
      }
      
      internal static function onKeyPressGlobal(param1:KeyboardEvent) : void
      {
         if(param1.keyCode === 16777238 || param1.keyCode === 27)
         {
            param1.keyCode = 27;
            param1.preventDefault();
            param1.stopPropagation();
         }
         if(modalDialog)
         {
            if(param1.keyCode === 27)
            {
               SureQuesion.backPressed(modalDialog);
            }
            return;
         }
         if(param1.keyCode === 27)
         {
            if(showStack.length === 0)
            {
               exitQuestion();
               param1.preventDefault();
               param1.stopPropagation();
               return;
            }
         }
         if(currentScene && !currentFader)
         {
            currentScene.onKeyDown(param1.keyCode);
            MButton.onKeyDown(param1.keyCode);
         }
      }
      
      public static function exitQuestion() : void
      {
         MStage.showQuestion(MLocale.g("SUREEXIT_TITLE"),MLocale.g("SUREEXIT_TEXT"),MLocale.g("YES"),MEngine.onTerminateInner,MLocale.g("NO"));
      }
      
      internal static function init(param1:Stage) : void
      {
         Multitouch.inputMode = "touchPoint";
         param1.addEventListener("touchBegin",onTouchBegin);
         param1.addEventListener("touchEnd",onTouchEnd);
         param1.addEventListener("touchMove",onTouchMove);
         param1.addEventListener("mouseDown",onMouseDownGlobal);
         param1.addEventListener("mouseUp",onMouseUpGlobal);
         param1.addEventListener("mouseMove",onMouseMoveGlobal);
         param1.addEventListener("keyDown",onKeyPressGlobal);
      }
      
      internal static function onTouchBegin(param1:*) : void
      {
         var _loc2_:TouchEvent = param1;
         MEngine.updateMousePos(_loc2_.stageX,_loc2_.stageY);
         TouchPoint.touchBegin(_loc2_.touchPointID,MEngine.mouseX,MEngine.mouseY,MButton.buttonUnderMouse());
      }
      
      internal static function onTouchEnd(param1:*) : void
      {
         var _loc2_:TouchEvent = param1;
         TouchPoint.touchEnd(_loc2_.touchPointID);
      }
      
      internal static function onTouchMove(param1:*) : void
      {
         var _loc2_:TouchEvent = param1;
         MEngine.updateMousePos(_loc2_.stageX,_loc2_.stageY);
         TouchPoint.touchMove(_loc2_.touchPointID,MEngine.mouseX,MEngine.mouseY);
      }
   }
}

