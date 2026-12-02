package engine.system
{
   import engine.MButton;
   import engine.MDisplayObjectContainer;
   import engine.MEngine;
   import engine.MStage;
   import engine.MTextField;
   
   public class SureQuesion
   {
      
      public static var okBtn:MButton;
      
      public static var noBtn:MButton;
      
      private static var title:MTextField;
      
      private static var onYesCallback:Function;
      
      private static var onNoCallback:Function;
      
      public function SureQuesion()
      {
         super();
      }
      
      public static function init(param1:MDisplayObjectContainer, param2:String, param3:String, param4:String, param5:Function, param6:String, param7:Function) : void
      {
         var _loc9_:Number = NaN;
         var _loc8_:Number = NaN;
         param1 = getElements(param1);
         if(title)
         {
            title.setText(param2);
         }
         if(okBtn && okBtn.label)
         {
            okBtn.label.setTranslatableText(param4);
            okBtn.callback = onYesProcess;
            onYesCallback = param5;
         }
         if(param6)
         {
            if(noBtn && noBtn.label)
            {
               noBtn.label.setTranslatableText(param6);
               noBtn.callback = onNoProcess;
               onNoCallback = param7;
            }
         }
         else
         {
            _loc9_ = 0;
            _loc8_ = 1;
            if(noBtn)
            {
               noBtn.visible = false;
               noBtn.enabled = false;
               _loc9_ += noBtn.x;
               _loc8_ += 1;
            }
            if(okBtn)
            {
               okBtn.x = (okBtn.x + _loc9_) / _loc8_;
            }
         }
         initTextLines(param1,param3);
      }
      
      public static function initTextLines(param1:MDisplayObjectContainer, param2:String) : void
      {
         var _loc4_:MTextField = null;
         var _loc3_:Array = param2.split(/[\n\r]/);
         var _loc6_:int = 1;
         var _loc5_:int = 1;
         while(param1.getChildrenByName("txt" + _loc5_))
         {
            _loc4_ = param1.getChildrenByName("txt" + _loc5_) as MTextField;
            if(_loc4_)
            {
               _loc4_.setText(null);
            }
            _loc5_++;
         }
         _loc6_ = (--_loc5_ - _loc3_.length) / 2 + 1;
         while(_loc3_.length > 0)
         {
            _loc4_ = param1.getChildrenByName("txt" + _loc6_) as MTextField;
            if(!_loc4_)
            {
               break;
            }
            _loc4_.setText(_loc3_.shift());
            _loc6_++;
         }
      }
      
      private static function onYesProcess() : void
      {
         if(MStage.modalHidding)
         {
            return;
         }
         if(!MEngine.sitelocked)
         {
            MStage.hideQuestion();
         }
         if(onYesCallback != null)
         {
            onYesCallback();
         }
      }
      
      private static function onNoProcess() : void
      {
         if(MStage.modalHidding)
         {
            return;
         }
         MStage.hideQuestion();
         if(onNoCallback != null)
         {
            onNoCallback();
         }
      }
      
      public static function disableQuestion(param1:MDisplayObjectContainer) : void
      {
         getElements(param1);
         if(okBtn)
         {
            okBtn.onOut();
            okBtn.enabled = false;
         }
         if(noBtn)
         {
            noBtn.onOut();
            noBtn.enabled = false;
         }
      }
      
      public static function backPressed(param1:MDisplayObjectContainer) : void
      {
         getElements(param1);
         if(noBtn)
         {
            noBtn.executeOnClick();
            return;
         }
         if(okBtn)
         {
            okBtn.executeOnClick();
            return;
         }
      }
      
      private static function getElements(param1:MDisplayObjectContainer) : MDisplayObjectContainer
      {
         var _loc2_:MDisplayObjectContainer = param1.getChildrenByName("container") as MDisplayObjectContainer;
         while(_loc2_)
         {
            param1 = _loc2_;
            _loc2_ = param1.getChildrenByName("container") as MDisplayObjectContainer;
         }
         okBtn = param1.getChildrenByName("okBtn") as MButton;
         noBtn = param1.getChildrenByName("noBtn") as MButton;
         title = param1.getChildrenByName("title") as MTextField;
         return param1;
      }
   }
}

