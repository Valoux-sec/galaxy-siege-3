package
{
   public class ParameterRange
   {
      
      public var startLevel:int;
      
      public var fortune:Number;
      
      public var currentValue:Number;
      
      public var minAbsStep:int = 0;
      
      public var stepAbs:Number = 0;
      
      public var stepMin:Number;
      
      public var stepRange:Number;
      
      public var minVal:Number = -1000000000;
      
      public function ParameterRange(param1:int, param2:Number, param3:Number)
      {
         super();
         this.startLevel = param1;
         this.fortune = param2 / 2;
         stepMin = 1 + 0.209 * param3;
         stepRange = 0.2 * param3;
      }
      
      public function reset() : void
      {
         currentValue = startLevel;
      }
      
      public function step() : void
      {
         if(stepAbs > 0)
         {
            currentValue += stepAbs;
         }
         var _loc1_:Number = currentValue * (stepMin + stepRange);
         if(minAbsStep != 0)
         {
            _loc1_ = Math.max(currentValue + minAbsStep,_loc1_);
         }
         currentValue = _loc1_;
         if(currentValue <= minVal)
         {
            currentValue = minVal;
            fortune = -100;
         }
      }
      
      public function priceStep(param1:int) : void
      {
         if(param1 < 2)
         {
            param1 = 2;
         }
         currentValue += startLevel * param1 / 3;
      }
   }
}

