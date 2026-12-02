package engine.system
{
   public function stepToR(param1:Number, param2:Number, param3:Number) : Number
   {
      if(param2 - param1 > 3.141592653589793)
      {
         param1 += 6.283185307179586;
      }
      else if(param2 - param1 < -3.141592653589793)
      {
         param1 -= 6.283185307179586;
      }
      if(Math.abs(param1 - param2) <= param3)
      {
         return param2;
      }
      if(param1 < param2)
      {
         return param1 + param3;
      }
      return param1 - param3;
   }
}

