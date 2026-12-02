package engine
{
   import engine.sound.Sounder;
   import engine.system.TouchPoint;
   import engine.system.call;
   import flash.geom.Point;
   import flash.geom.Rectangle;
   
   public class MButton extends MSprite
   {
      
      public static var clickedButton:MButton;
      
      public static var overedButton:MButton;
      
      public static var downedButton:MButton;
      
      private static var b:MButton;
      
      private static var allButtons:Array = [];
      
      private static var everyButtons:Array = [];
      
      private static var tp:Point = new Point();
      
      public var onClick:String;
      
      public var label:MTextField;
      
      public var rect:Rectangle;
      
      public var tag:int;
      
      public var enabled:Boolean = true;
      
      public var hotKey:int = 0;
      
      public var clickSound:int = 0;
      
      public var overSound:int = 0;
      
      public var tip:MDisplayObject;
      
      public var callback:Function;
      
      internal var highlightPhase:Number = 0;
      
      public var ownedTouch:TouchPoint;
      
      public function MButton()
      {
         super();
         everyButtons.push(this);
      }
      
      public static function highlightAllButtons() : void
      {
         for each(b in everyButtons)
         {
            b.highlight();
         }
      }
      
      public static function clearAllButtonsList() : void
      {
         allButtons.length = 0;
      }
      
      internal static function onSceneHide() : void
      {
         for each(var _loc1_:MButton in allButtons)
         {
            _loc1_.onOut();
            if(_loc1_.tip)
            {
               _loc1_.tip.alpha = 0;
            }
         }
         overedButton = null;
         downedButton = null;
         clickedButton = null;
      }
      
      private static function mouseMovedNotLong() : Boolean
      {
         if(Math.abs(MStage.mouseDownX - MEngine.mouseX) < 36)
         {
            if(Math.abs(MStage.mouseDownY - MEngine.mouseY) < 36)
            {
               return true;
            }
         }
         return false;
      }
      
      public static function onMouseDown() : void
      {
         onMouseMove();
         for each(b in allButtons)
         {
            if(b.isHit())
            {
               b.onDown();
               return;
            }
         }
      }
      
      public static function buttonUnderMouse() : MButton
      {
         for each(b in allButtons)
         {
            if(b.isHit())
            {
               return b;
            }
         }
         return null;
      }
      
      public static function onMouseUp() : void
      {
         if(downedButton)
         {
            downedButton.onUp();
         }
      }
      
      public static function onMouseMove() : void
      {
         if(overedButton)
         {
            if(!overedButton.isHit())
            {
               overedButton.onOut();
               overedButton = null;
            }
         }
         for each(b in allButtons)
         {
            if(b != overedButton)
            {
               if(b.isHit())
               {
                  b.onOver();
                  return;
               }
            }
            else if(b.isHit())
            {
               return;
            }
         }
      }
      
      public static function onKeyDown(param1:int) : void
      {
         for each(b in allButtons)
         {
            if(b.hotKey === param1)
            {
               if(b.isEnabled())
               {
                  b.executeOnClick();
                  return;
               }
            }
         }
      }
      
      public function highlight() : void
      {
         if(isEnabled())
         {
            highlightPhase = 1;
         }
      }
      
      public function enable() : void
      {
         enabled = true;
      }
      
      public function disable() : void
      {
         enabled = false;
      }
      
      public function setHotKey(param1:String) : void
      {
         hotKey = param1.charCodeAt(0);
         if(hotKey === 27)
         {
            throw new Error("Esc key reserved to close current scene (back) button");
         }
      }
      
      override internal function newPreConstruction() : void
      {
         super.newPreConstruction();
         rect = new Rectangle(-70,-26,140,52);
         onClick = null;
         callback = null;
      }
      
      public function onOut() : void
      {
         r = 0;
         scale = 1;
         if(name != "fxButton" && name != "musicButton")
         {
            frame = 0;
         }
      }
      
      public function onDown() : void
      {
         downedButton = this;
         scale = 0.94;
      }
      
      public function onUp() : void
      {
         if(mouseMovedNotLong())
         {
            executeOnClick();
         }
         downedButton = null;
         scale = 1;
      }
      
      override public function update() : void
      {
         if(enabled)
         {
            if(highlightPhase > 0)
            {
               r = Math.sin(highlightPhase * 20) * 0.32 * highlightPhase * (128 / (rect.width + rect.height));
               highlightPhase -= 0.02;
               if(highlightPhase <= 0)
               {
                  r = 0;
               }
            }
            allButtons.unshift(this);
         }
         if(tip)
         {
            if(overedButton === this)
            {
               if(tip.alpha < 1)
               {
                  tip.alpha += 0.1;
               }
            }
            else if(tip.alpha > 0)
            {
               tip.alpha -= 0.1;
            }
         }
      }
      
      public function onOver() : void
      {
         Sounder.snd(overSound);
         overedButton = this;
         if(totalFrames === 2)
         {
            frame = 1;
         }
      }
      
      public function isEnabled() : Boolean
      {
         return enabled && visible_Global;
      }
      
      public function isHit() : Boolean
      {
         var _loc1_:Number = MEngine.mouseX;
         var _loc2_:Number = MEngine.mouseY;
         if(isEnabled() && !MStage.disableAllButtons)
         {
            if(parent)
            {
               parent.globalToLocal(_loc1_,_loc2_,tp);
               _loc1_ = tp.x - x;
               _loc2_ = tp.y - y;
               if(_loc1_ > rect.left)
               {
                  if(_loc1_ < rect.right)
                  {
                     if(_loc2_ > rect.top)
                     {
                        if(_loc2_ < rect.bottom)
                        {
                           return true;
                        }
                     }
                  }
               }
            }
         }
         return false;
      }
      
      public function executeOnClick() : void
      {
         if(!MStage.disableAllButtons)
         {
            clickedButton = this;
            if(callback != null)
            {
               callback();
            }
            if(onClick)
            {
               call(onClick,this);
            }
            Sounder.snd(clickSound);
            clickedButton = null;
         }
      }
      
      override public function constructor() : void
      {
         super.constructor();
      }
      
      override public function destructor() : void
      {
         if(overedButton === this)
         {
            overedButton = null;
         }
         if(downedButton === this)
         {
            downedButton = null;
         }
         var _loc1_:int = allButtons.indexOf(this);
         if(_loc1_ >= 0)
         {
            allButtons.splice(_loc1_,1);
         }
      }
   }
}

