package gameObjects
{
   import engine.Lib;
   import engine.MDisplayObject;
   import engine.MDisplayObjectContainer;
   import engine.MSprite;
   import engine.MStage;
   import flash.geom.Rectangle;
   
   public class Generator extends MDisplayObject
   {
      
      public var delay:int;
      
      private var delayCounter:int;
      
      public var count:int = -1;
      
      public var libReference:String;
      
      public var xSpeed:Number;
      
      public var randomXSpeed:Number;
      
      public var ySpeed:Number;
      
      public var randomYSpeed:Number;
      
      public var area:Rectangle;
      
      public var enabled:Boolean = true;
      
      public function Generator()
      {
         super();
      }
      
      override public function constructor() : void
      {
         delayCounter = delay;
      }
      
      public function enable() : void
      {
         enabled = true;
      }
      
      public function disable() : void
      {
         enabled = false;
      }
      
      override public function update() : void
      {
         var _loc1_:MSprite = null;
         var _loc2_:Number = NaN;
         if(enabled)
         {
            if(count != 0)
            {
               delayCounter = delayCounter - 1;
               if(delayCounter <= 0)
               {
                  delayCounter = delay;
                  count = count - 1;
                  _loc1_ = Lib.loadObject(libReference);
                  _loc1_.xSpeed = xSpeed + Math.random() * randomXSpeed;
                  _loc1_.ySpeed = ySpeed + Math.random() * randomYSpeed;
                  if(r_Global != 0)
                  {
                     _loc2_ = _loc1_.xSpeed * cos_Global + _loc1_.ySpeed * sin_Global;
                     _loc1_.ySpeed = _loc1_.ySpeed * cos_Global - _loc1_.xSpeed * sin_Global;
                     _loc1_.xSpeed = _loc2_;
                  }
                  _loc1_.x = x_Global + area.x + Math.random() * area.width;
                  _loc1_.y = y_Global + area.y + Math.random() * area.height;
                  MStage.currentScene.addChild(_loc1_);
                  if(_loc1_ is MDisplayObjectContainer)
                  {
                     (_loc1_ as MDisplayObjectContainer).recalcGlobalsRecursive();
                  }
                  else
                  {
                     _loc1_.recalcGlobals();
                  }
               }
            }
         }
      }
   }
}

