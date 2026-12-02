package engine.system
{
   public function stepTo(param1:Number, param2:Number, param3:Number) : Number
   {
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

