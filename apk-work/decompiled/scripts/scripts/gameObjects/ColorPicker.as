package gameObjects
{
   import engine.MEngine;
   import engine.MSprite;
   import engine.system.Keys;
   
   public class ColorPicker extends MSprite
   {
      
      public static var R:Number;
      
      public static var G:Number;
      
      public static var B:Number;
      
      private var prevClick:Boolean;
      
      public function ColorPicker()
      {
         super();
      }
      
      public static function calculateColor0_6(param1:Number) : void
      {
         R = G = B = 0;
         var _loc2_:Number = param1 % 1;
         switch(int(param1))
         {
            case 0:
               R = 1;
               G = _loc2_;
               break;
            case 1:
               R = 1 - _loc2_;
               G = 1;
               break;
            case 2:
               G = 1;
               B = _loc2_;
               break;
            case 3:
               G = 1 - _loc2_;
               B = 1;
               break;
            case 4:
               B = 1;
               R = _loc2_;
               break;
            case 5:
               B = 1 - _loc2_;
               R = 1;
         }
      }
      
      override public function update() : void
      {
         var _loc1_:Number = NaN;
         if(prevClick != Keys.is_click)
         {
            prevClick = Keys.is_click;
            if(prevClick)
            {
               if(Math.abs(y_Global - MEngine.mouseY) < 16)
               {
                  if(Math.abs(x_Global - MEngine.mouseX) < 256)
                  {
                     _loc1_ = MEngine.mouseX - x_Global + 256;
                     if(_loc1_ < 41)
                     {
                        R = G = B = 1;
                        onClick();
                     }
                     else if(_loc1_ > 471)
                     {
                        R = G = B = 0;
                        onClick();
                     }
                     else
                     {
                        _loc1_ = (_loc1_ - 41) / 71.66666666666667;
                        calculateColor0_6(_loc1_);
                        onClick();
                     }
                  }
               }
            }
         }
      }
      
      private function onClick() : void
      {
      }
   }
}

