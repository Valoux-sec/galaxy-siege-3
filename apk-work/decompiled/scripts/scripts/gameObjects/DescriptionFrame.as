package gameObjects
{
   import engine.MFillSprite;
   import engine.MSprite;
   import engine.MTextField;
   
   public class DescriptionFrame extends MSprite
   {
      
      public var title:MTextField;
      
      public var txt1:MTextField;
      
      public var txt2:MTextField;
      
      public var txt3:MTextField;
      
      public var txt4:MTextField;
      
      public var txt5:MTextField;
      
      public var image:MSprite;
      
      public var noice:MFillSprite;
      
      private var phase:Number = 0;
      
      private var hidding:Boolean;
      
      private var lines:Array = [];
      
      public function DescriptionFrame()
      {
         super();
      }
      
      override public function constructor() : void
      {
         visible = false;
         hidding = true;
         lines.length = 0;
         lines.push(txt1);
         lines.push(txt2);
         lines.push(txt3);
         lines.push(txt4);
         lines.push(txt5);
      }
      
      public function show(param1:String, param2:String) : void
      {
         var _loc4_:MTextField = null;
         if(hidding)
         {
            phase = 0;
         }
         else
         {
            phase = 1;
         }
         noice.visible = true;
         if(Math.random() > 0.5)
         {
            noice.scaleX = -1;
         }
         else
         {
            noice.scaleX = 1;
         }
         if(Math.random() > 0.5)
         {
            noice.scaleY = -1.32;
         }
         else
         {
            noice.scaleY = 1.32;
         }
         hidding = false;
         this.title.setText(param1);
         var _loc3_:Array = param2.split("\n");
         var _loc5_:int = 0;
         while(_loc5_ < _loc3_.length && _loc5_ < lines.length)
         {
            _loc4_ = lines[_loc5_];
            _loc4_.setText(_loc3_[_loc5_]);
            _loc4_.visible = true;
            _loc5_++;
         }
         while(_loc5_ < lines.length)
         {
            _loc4_ = lines[_loc5_];
            _loc4_.visible = false;
            _loc5_++;
         }
      }
      
      public function hide() : void
      {
         hidding = true;
      }
      
      override public function update() : void
      {
         if(hidding)
         {
            if(alpha > 0)
            {
               scale -= 0.01;
               alpha -= 0.1;
               noice.visible = true;
               noice.alpha += 0.3;
               if(alpha <= 0)
               {
                  visible = false;
               }
            }
         }
         else
         {
            phase += 0.1;
            if(phase < 1)
            {
               visible = true;
               scale = 1.2 - phase * 0.2;
               alpha = phase;
               noice.alpha = 1;
               noice.y_repeat = 7;
            }
            else if(phase < 3)
            {
               scale = 1;
               alpha = 1;
               noice.alpha = Math.min(1,3 - phase);
               noice.y_repeat = 10 - phase * 3;
            }
            else
            {
               noice.visible = false;
            }
         }
      }
   }
}

