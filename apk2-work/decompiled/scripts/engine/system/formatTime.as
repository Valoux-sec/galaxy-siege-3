package engine.system
{
   public function formatTime(param1:int) : String
   {
      var _loc4_:int = param1 / 60;
      var _loc3_:int = _loc4_ / 60;
      var _loc2_:String = _loc3_.toString() + ":";
      _loc4_ %= 60;
      param1 %= 60;
      if(_loc4_ < 10)
      {
         _loc2_ += "0";
      }
      _loc2_ += _loc4_.toString() + ":";
      if(param1 < 10)
      {
         _loc2_ += "0";
      }
      return _loc2_ + param1.toString();
   }
}

