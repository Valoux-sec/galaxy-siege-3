package engine
{
   import engine.system.Keys;
   import flash.geom.Point;
   
   public class MJoystick extends MButton
   {
      
      private static var p:Point = new Point();
      
      public var downed:Boolean = false;
      
      public var isKeysController:Boolean;
      
      private var baseX:Number;
      
      private var baseY:Number;
      
      private var downX:Number;
      
      private var downY:Number;
      
      public var angle:Number;
      
      public function MJoystick()
      {
         super();
      }
      
      override public function constructor() : void
      {
         super.constructor();
         baseX = x;
         baseY = y;
      }
      
      override public function onDown() : void
      {
         super.onDown();
         downed = true;
         downX = MEngine.mouseX;
         downY = MEngine.mouseY;
         xSpeed = 0;
         ySpeed = 0;
      }
      
      override public function update() : void
      {
         var _loc1_:Number = NaN;
         var _loc2_:Number = NaN;
         super.update();
         if(alpha > 0.5)
         {
            alpha -= 0.001;
         }
         if(scale > 1)
         {
            scale -= 0.01;
         }
         if(!ownedTouch)
         {
            if(downed)
            {
               if(isKeysController)
               {
                  Keys.is_left = false;
                  Keys.is_right = false;
                  Keys.is_up = false;
                  Keys.is_down = false;
               }
               downed = false;
            }
         }
         if(downed || ownedTouch)
         {
            downed = true;
            if(isKeysController)
            {
               Keys.is_left = false;
               Keys.is_right = false;
               Keys.is_up = false;
               Keys.is_down = false;
            }
            _loc1_ = ownedTouch.X - ownedTouch.startX;
            _loc2_ = ownedTouch.Y - ownedTouch.startY;
            if(isKeysController)
            {
               if(_loc1_ <= -20)
               {
                  Keys.is_left = true;
                  _loc1_ = -20;
               }
               if(_loc1_ >= 20)
               {
                  Keys.is_right = true;
                  _loc1_ = 20;
               }
               if(_loc2_ <= -20)
               {
                  Keys.is_up = true;
                  _loc2_ = -20;
               }
               if(_loc2_ >= 20)
               {
                  Keys.is_down = true;
                  _loc2_ = 20;
               }
            }
            else
            {
               angle = Math.atan2(_loc2_,_loc1_);
               p.x = _loc1_;
               p.y = _loc2_;
               if(p.length > 40)
               {
                  p.normalize(40);
                  _loc1_ = p.x;
                  _loc2_ = p.y;
               }
            }
            x = baseX + _loc1_;
            y = baseY + _loc2_;
         }
         else
         {
            xSpeed += (baseX - x) / 4;
            ySpeed += (baseY - y) / 4;
            xSpeed *= 0.6;
            ySpeed *= 0.6;
         }
      }
   }
}

