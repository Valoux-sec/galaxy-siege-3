package gameObjects
{
   import engine.MSprite;
   import engine.system.getObjectByName;
   
   public class LevelBar extends MSprite
   {
      
      public var getter:Function;
      
      public var getterCallback:String;
      
      public var max:Number;
      
      public var min:Number;
      
      public var flashIfLow:Boolean;
      
      private var size:Number;
      
      private var needInit:Boolean;
      
      private var phase:int;
      
      public function LevelBar()
      {
         super();
      }
      
      override public function constructor() : void
      {
         size = scaleX;
         needInit = true;
         if(getterCallback)
         {
            getter = getObjectByName(getterCallback,this);
         }
      }
      
      override public function update() : void
      {
         var _loc1_:Number = NaN;
         try
         {
            if(needInit)
            {
               x -= w_Global;
               needInit = false;
            }
            _loc1_ = getter();
            _loc1_ = (_loc1_ - min) / (max - min);
            scaleX = size * _loc1_;
            midX = w_Global;
            if(flashIfLow)
            {
               if(_loc1_ < 0.1)
               {
                  phase = phase + 1;
                  visible = (phase & 4) != 0;
               }
               else
               {
                  visible = true;
               }
            }
         }
         catch(e:Error)
         {
         }
      }
   }
}

