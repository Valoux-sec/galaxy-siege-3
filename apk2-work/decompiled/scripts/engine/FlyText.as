package engine
{
   public class FlyText extends MTextField
   {
      
      private var phase:int;
      
      public function FlyText()
      {
         super();
      }
      
      public static function flyText(param1:String, param2:Number = NaN, param3:Number = NaN, param4:String = "flyText", param5:int = 0) : void
      {
         if(isNaN(param2))
         {
            param2 = 820 / 2;
         }
         if(isNaN(param3))
         {
            param3 = 480 / 2;
         }
         var _loc6_:FlyText = Lib.loadObject(param4);
         _loc6_.setText(param1);
         _loc6_.phase = param1.length * 6 + param5;
         _loc6_.checkBuffersAndUpdateView();
         if(param2 < _loc6_.fieldWidth / 2 + 5)
         {
            param2 = _loc6_.fieldWidth / 2 + 5;
         }
         if(param2 > 820 - (_loc6_.fieldWidth / 2 + 5))
         {
            param2 = 820 - (_loc6_.fieldWidth / 2 + 5);
         }
         _loc6_.alpha = 0;
         _loc6_.borderAlpha = 0;
         _loc6_.x = param2;
         _loc6_.y = param3;
         if(MStage.modalDialog && !MStage.modalHidding)
         {
            MStage.modalDialog.addChild(_loc6_);
         }
         else
         {
            MStage.currentScene.addChild(_loc6_);
         }
         _loc6_.recalcGlobals();
      }
      
      override public function update() : void
      {
         y -= 1;
         phase = phase - 1;
         if(phase <= 0)
         {
            alpha -= 0.05;
            borderAlpha = alpha;
            if(alpha <= 0)
            {
               remove();
            }
         }
         else if(alpha < 1)
         {
            alpha += 0.2;
            borderAlpha = alpha;
         }
      }
   }
}

