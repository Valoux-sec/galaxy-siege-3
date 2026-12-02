package engine.system
{
   public function formatPoints(param1:int, param2:String = "$") : String
   {
      var _loc6_:int = 0;
      if(param1 === 0)
      {
         return "- - -";
      }
      var _loc4_:Boolean = param1 < 0;
      if(_loc4_)
      {
         param1 = -param1;
      }
      var _loc5_:String = param1.toString();
      var _loc3_:String = "";
      while(_loc5_.length > 0)
      {
         if(_loc3_ != "")
         {
            _loc3_ = "," + _loc3_;
         }
         _loc6_ = Math.max(0,_loc5_.length - 3);
         _loc3_ = _loc5_.substring(_loc6_) + _loc3_;
         _loc5_ = _loc5_.substr(0,_loc6_);
      }
      if(_loc4_)
      {
         return "-" + param2 + _loc3_;
      }
      return param2 + _loc3_;
   }
}

