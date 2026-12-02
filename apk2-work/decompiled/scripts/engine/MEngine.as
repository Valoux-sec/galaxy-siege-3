package engine
{
   import engine.achievements.RecordsRoom;
   import engine.achievements.SubmitDialogue;
   import engine.ads.*;
   import engine.reest.*;
   import engine.sound.*;
   import engine.system.*;
   import engine.system.text.*;
   import engine.triggers.*;
   import engine.tween.HideTween;
   import engine.tween.TryasTween;
   import flash.desktop.NativeApplication;
   import flash.display.*;
   import flash.display3D.*;
   import flash.events.*;
   import flash.text.*;
   import flash.ui.*;
   import flash.utils.*;
   import mx.core.*;
   
   public class MEngine extends MovieClip
   {
      
      private static const FORCE_SOFTWARE_MODE:Boolean = false;
      
      public static var filtring:String = "linear";
      
      public static const PI2:Number = 6.283185307179586;
      
      public static var hardware:Boolean = true;
      
      public static const W:Number = 820;
      
      public static const H:Number = 480;
      
      public static var active:Boolean = true;
      
      public static var keyPresed:int = -1;
      
      protected static var _width:Number;
      
      protected static var _height:Number;
      
      private static var _time:Number = 0;
      
      private static var skipLimit:int = 0;
      
      private static var slowMotionLevel:Number = 1;
      
      private static var slowMotionCounter:Number = 0;
      
      public static var sizeMultiplierX:Number = 1;
      
      public static var sizeMultiplierY:Number = 1;
      
      public static const fps:int = 60;
      
      public static const fps_inv:Number = 16.666666666666668;
      
      internal static var xml_textures:Array;
      
      public static var instance:MEngine;
      
      private static var delayToInit:int = 0;
      
      public static var noPauseWhenDeactivate:Boolean = false;
      
      public static var mouseX:Number = 0;
      
      public static var mouseY:Number = 0;
      
      public static var sitelocked:Boolean = false;
      
      public static var c_text:Class;
      
      public static var c_greest:Class;
      
      public static var c_classes:Class;
      
      public static var c_sounds:Class;
      
      public static var c_reflections:Class;
      
      public static var c_sceneslib:Class;
      
      public static var c_objectslib:Class;
      
      public static var c_fonts:Class;
      
      public static var onContextCreatedCallback:Function;
      
      public static var onDeactivateCallBack:Function;
      
      public static var onActivateCallBack:Function;
      
      private static var firstCall:Boolean = true;
      
      internal static var currentCursorPointer:Boolean;
      
      public static var dbgInfo:*;
      
      private static var mustHaveItTranslation:Array = new Array("SUREEXIT_TITLE","SUREEXIT_TEXT","YES","NO","OK","SITELOCK_TEXT","SITELOCK_TITLE","CURRENTCOUNT:","TROPHYROOM","CLICKHERE");
      
      public var _stage:*;
      
      private var context:*;
      
      public var errorCallback:Function;
      
      private var contextWiteCounter:int = 0;
      
      public var bufferW:int;
      
      public var bufferH:int;
      
      public function MEngine()
      {
         var _loc6_:* = null;
         var _loc5_:* = null;
         var _loc4_:* = null;
         var _loc7_:* = null;
         var _loc8_:* = null;
         super();
         instance = this;
         formatTime(0);
         var _loc3_:Function = getObjectByName;
         var _loc2_:String = "";
         if(_loc2_.length > 0)
         {
            xml_textures = _loc2_.split(",");
         }
         mouseChildren = true;
         delayToInit = 0;
         if(stage)
         {
            onAddedToStage();
         }
         else
         {
            addEventListener("addedToStage",onAddedToStage);
         }
         var _loc1_:Number = stepTo(0,1,0.1);
      }
      
      private static function holders() : void
      {
         new Array(GoogleAnality,InAppPurc,HiscoreManager,RateBoxManager,AdMobManager,FacebookMobile,MJoystick,RecordsRoom,SubmitDialogue,HideTween,TryasTween);
      }
      
      internal static function updateMousePos(param1:Number, param2:Number) : void
      {
         if(Keys.is_click)
         {
            if(param1 < 820 * sizeMultiplierX * 2)
            {
               param2 < 480 * sizeMultiplierY * 2;
               mouseX = param1 / sizeMultiplierX;
               mouseY = param2 / sizeMultiplierY;
            }
         }
      }
      
      public static function texturesCheck() : Boolean
      {
         var _loc7_:int = 0;
         var _loc9_:int = 0;
         var _loc2_:String = null;
         var _loc8_:String = "";
         if(!_loc8_ || true)
         {
            return false;
         }
         var _loc3_:Array = _loc8_.split(",");
         var _loc4_:String = instance.stage.root.loaderInfo.url.split("/")[2];
         var _loc1_:Array = _loc4_.split(".");
         _loc4_ = "";
         if(_loc1_.length > 0)
         {
            _loc4_ = _loc1_.pop();
         }
         if(_loc1_.length > 0)
         {
            _loc4_ = _loc1_.pop() + "." + _loc4_;
         }
         debugOut("starting at: " + _loc4_);
         if(!_loc8_ || true)
         {
            return false;
         }
         var _loc6_:int = 14;
         _loc7_ = 0;
         while(_loc7_ < _loc4_.length)
         {
            _loc9_ = _loc4_.charCodeAt(_loc7_);
            _loc6_ += (_loc9_ ^ 0x0B) * (_loc7_ + 1);
            _loc6_ = _loc6_ ^ 7;
            _loc7_++;
         }
         for each(var _loc5_:String in _loc3_)
         {
            _loc2_ = "";
            if(_loc5_ === _loc6_.toString())
            {
               return false;
            }
         }
         sitelocked = true;
         MStage.showQuestion(MLocale.g("SITELOCK_TITLE"),MLocale.g("SITELOCK_TEXT"),MLocale.g("OK"),onClickSitelock);
         return true;
      }
      
      public static function onClickSitelock() : void
      {
         MStage.openURL("");
      }
      
      public static function getAppVersion() : String
      {
         var _loc1_:XML = null;
         var _loc3_:Namespace = null;
         var _loc2_:* = null;
         try
         {
            _loc1_ = NativeApplication.nativeApplication.applicationDescriptor;
            _loc3_ = _loc1_.namespace();
            return _loc1_._loc3_::versionNumber[0];
         }
         catch(e:Error)
         {
         }
         return "v n/a";
      }
      
      public static function resetTimer() : void
      {
         _time = getTimer();
      }
      
      public static function slowMotion(param1:Number = 0.08) : void
      {
         slowMotionLevel = param1;
      }
      
      private static function updateModalDialog() : void
      {
         if(MStage.modalDialog)
         {
            MStage.modalDialog.updateInner();
            if(MStage.modalHidding)
            {
               MStage.modalDialog.alpha -= 0.1;
               if(MStage.modalDialog.alpha <= 0)
               {
                  MStage.modalDialogRemove();
               }
            }
         }
         keyPresed = -1;
      }
      
      internal static function onTerminateInner() : void
      {
         Settings.flush();
         instance.onTerminate();
         if(Boolean(MStage.onExitCallback))
         {
            MStage.onExitCallback();
         }
         NativeApplication.nativeApplication.exit();
      }
      
      public static function updateKeepAvake() : void
      {
         try
         {
            if(MStage.currentScene.keepAvake)
            {
               NativeApplication.nativeApplication.systemIdleMode = "keepAwake";
            }
            else
            {
               NativeApplication.nativeApplication.systemIdleMode = "normal";
            }
         }
         catch(e:Error)
         {
         }
      }
      
      public static function debugOut(param1:*) : void
      {
      }
      
      public static function debugCLS() : void
      {
      }
      
      public function init() : void
      {
      }
      
      public function onTerminate() : void
      {
      }
      
      protected function onAddedToStage(param1:Event = null) : void
      {
         if(delayToInit === 0)
         {
            try
            {
               stage.color = 0;
            }
            catch(e:Error)
            {
            }
            addEventListener("enterFrame",onAddedToStage);
         }
         delayToInit = delayToInit + 1;
         if(delayToInit > 6)
         {
            removeEventListener("enterFrame",onAddedToStage);
            initEngine();
         }
      }
      
      private function initEngine() : void
      {
         Keys.init(stage);
         removeEventListener("addedToStage",onAddedToStage);
         addEventListener("activate",flashActivate);
         addEventListener("deactivate",flashDeactivate);
         stage.quality = "high";
         stage.scaleMode = "noScale";
         _width = stage.stageWidth;
         _height = stage.stageHeight;
         debugOut("W:" + _width);
         debugOut("H:" + _height);
         stage.scaleMode = "showAll";
         active = true;
         MStage.init(stage);
         try
         {
            subInit();
         }
         catch(e:Error)
         {
            try
            {
               debugOut("Context3D error: " + e.message);
            }
            catch(se:Error)
            {
            }
            onStage3DError();
         }
      }
      
      private function subInit() : void
      {
         var _loc1_:ContextMenu = new ContextMenu();
         _loc1_.hideBuiltInItems();
         contextMenu = _loc1_;
         requestContext();
      }
      
      private function requestContext() : void
      {
         try
         {
            requestContextSub();
         }
         catch(e:Error)
         {
            try
            {
               debugOut("Context3D error: " + e.message);
            }
            catch(se:Error)
            {
            }
            onStage3DError();
         }
      }
      
      private function requestContextSub() : void
      {
         var _loc2_:Function = null;
         var _loc1_:String = null;
         removeEventListener("enterFrame",onFrameGlobal);
         addEventListener("enterFrame",contextWaitTimer);
         if(!_stage || !_stage.hasEventListener("context3DCreate"))
         {
            _stage = stage.stage3Ds[0];
            _stage.addEventListener("context3DCreate",onContext);
            if(!_stage.hasEventListener("error"))
            {
               _stage.addEventListener("error",onStage3DError,false,1,true);
            }
            _loc2_ = _stage.requestContext3D;
            _loc1_ = "auto";
            _loc2_(_loc1_);
         }
      }
      
      private function getStringFromClassByteArray(param1:Class) : String
      {
         var _loc2_:ByteArray = new param1();
         return _loc2_.readUTFBytes(_loc2_.bytesAvailable);
      }
      
      private function onContextSub() : void
      {
         removeEventListener("enterFrame",contextWaitTimer);
         if(_stage)
         {
            _stage.removeEventListener("context3DCreate",onContext);
         }
         resizeScreen(_width,_height);
         if(firstCall)
         {
            MLocale.init(stage,getStringFromClassByteArray(c_text));
            Reests.greest = new Reest();
            Reests.greest.instanceName = "R" + MSprite.renderMode + MSprite.renderMode + MTileGrid.renderMode;
            Reests.oreest = new Reest();
            Reests.sreest = new Reest();
            Reests.greest.fromXML(new XML(getStringFromClassByteArray(c_greest)));
            Reests.oreest.fromXML(new XML(getStringFromClassByteArray(c_classes)));
            Reests.sreest.fromXML(new XML(getStringFromClassByteArray(c_sounds)));
            Lib.reflectionsFromXML(new XML(getStringFromClassByteArray(c_reflections)));
            Reests.greest.initTextureRectangleData();
            Reests.oreest.initClassesData();
            Reests.sreest.initClassesData();
            debugOut("version: " + getAppVersion());
            Lib.fromXML(new XML(getStringFromClassByteArray(c_sceneslib)),new XML(getStringFromClassByteArray(c_objectslib)));
         }
         MT.initAll();
         if(firstCall)
         {
            Sounder.initAllSounds();
         }
         if(firstCall || !hardware)
         {
            MFont.fromXML(new XML(getStringFromClassByteArray(c_fonts)));
            MTextField.resetFonts();
         }
         MStage.stageWidth = stage.stageWidth;
         MStage.stageHeight = stage.stageHeight;
         if(firstCall)
         {
            stage.align = "TL";
            stage.scaleMode = "noScale";
            init();
         }
         addEventListener("enterFrame",onFrameGlobal);
         resetTimer();
         firstCall = false;
         if(onContextCreatedCallback != null)
         {
            onContextCreatedCallback();
         }
      }
      
      public function flashDeactivate(param1:Event = null) : void
      {
         try
         {
            NativeApplication.nativeApplication.systemIdleMode = "normal";
         }
         catch(er:Error)
         {
         }
         if(onDeactivateCallBack != null)
         {
            onDeactivateCallBack();
         }
         if(active && (!noPauseWhenDeactivate || true))
         {
            active = false;
            keyPresed = -1;
            Music.deactivate();
         }
         TouchPoint.clear();
         Keys.resetAll();
         Settings.flush();
         MStage.onMouseUpGlobal(null);
      }
      
      public function flashActivate(param1:Event = null) : void
      {
         active = true;
         try
         {
            if(MStage.currentScene)
            {
               updateKeepAvake();
            }
            else
            {
               NativeApplication.nativeApplication.systemIdleMode = "normal";
            }
         }
         catch(er:Error)
         {
         }
         if(onActivateCallBack != null)
         {
            onActivateCallBack();
         }
         debugOut("ACTIVATE");
         Music.activate();
         resetTimer();
      }
      
      protected function onContext(param1:Event) : void
      {
         try
         {
            onContextSub();
         }
         catch(e:Error)
         {
            exceptionProcess(e);
         }
      }
      
      private function exceptionProcess(param1:Error) : void
      {
         if(hardware && false)
         {
            if(context)
            {
               context.dispose();
            }
            hardware = false;
            context = null;
            MStage.context = context;
            onStage3DError();
         }
         else
         {
            showFatalError(param1.message + param1.getStackTrace());
         }
      }
      
      private function onFrameGlobal(param1:Event) : void
      {
         if(context)
         {
            if(context.driverInfo === "Disposed")
            {
               if(active)
               {
                  debugOut("CONTEXT LOSED!!!");
                  requestContext();
               }
               return;
            }
         }
         Sounder.onFrame();
         var _loc2_:Number = getTimer();
         if(slowMotionLevel < 1)
         {
            slowMotionLevel *= 1.018;
            if(slowMotionLevel > 1)
            {
               slowMotionLevel = 1;
            }
         }
         if(active)
         {
            skipLimit = 0;
            if(_loc2_ - _time > 16.666666666666668)
            {
               while(_loc2_ - _time > 16.666666666666668)
               {
                  _time += 16.666666666666668;
                  skipLimit = skipLimit + 1;
                  if(skipLimit >= 4)
                  {
                     _time = _loc2_;
                     break;
                  }
                  slowMotionCounter += slowMotionLevel;
                  if(slowMotionCounter >= 1)
                  {
                     slowMotionCounter -= 1;
                     try
                     {
                        MStage.updateGlobal();
                        updateModalDialog();
                     }
                     catch(e:Error)
                     {
                        exceptionProcess(e);
                     }
                  }
               }
               renderInner();
            }
            skipLimit = 7;
         }
         else
         {
            updateModalDialog();
            _time = _loc2_;
            skipLimit = skipLimit + 1;
            if(skipLimit > 8)
            {
               skipLimit = 0;
            }
         }
         if(currentCursorPointer != MStage.cursorPointer)
         {
            currentCursorPointer = MStage.cursorPointer;
         }
      }
      
      private function renderInner() : void
      {
         if(context)
         {
            if(context.driverInfo === "Disposed")
            {
               return;
            }
         }
         try
         {
            MStage.renderGlobal();
         }
         catch(e:Error)
         {
            exceptionProcess(e);
         }
      }
      
      private function contextWaitTimer(param1:Event) : void
      {
         contextWiteCounter = contextWiteCounter + 1;
         if(contextWiteCounter > 160)
         {
            removeEventListener("enterFrame",contextWaitTimer);
            onStage3DError();
            if(_stage && _stage.hasEventListener("error"))
            {
               _stage.removeEventListener("error",onStage3DError);
            }
         }
      }
      
      public function resizeScreen(param1:Number, param2:Number) : void
      {
         sizeMultiplierX = param1 / 820;
         sizeMultiplierY = param2 / 480;
         if(_stage)
         {
            _stage.x = 0;
            _stage.y = 0;
            if(hardware)
            {
               context = _stage.context3D;
               MStage.context = context;
               Context.init(context);
               (context as Context3D).configureBackBuffer(param1,param2,0,false);
               (context as Context3D).enableErrorChecking = false;
            }
         }
         bufferW = param1;
         bufferH = param2;
         if(!hardware)
         {
            SoftwareR.bitmap.x = 0;
            SoftwareR.bitmap.y = 0;
         }
         debugOut("smX:" + sizeMultiplierX);
         debugOut("smY:" + sizeMultiplierY);
      }
      
      private function onStage3DError(param1:ErrorEvent = null) : void
      {
         if(context)
         {
            if(_stage && _stage.hasEventListener("error"))
            {
               _stage.removeEventListener("error",onStage3DError);
            }
            onTerminateInner();
            return;
         }
         if(param1)
         {
            showFatalError(param1.text);
         }
      }
      
      private function showFatalError(param1:String) : void
      {
         debugOut(param1);
      }
      
      private function imitateContextLose() : void
      {
         debugOut("Context losing imitation...");
         context.dispose();
      }
   }
}

