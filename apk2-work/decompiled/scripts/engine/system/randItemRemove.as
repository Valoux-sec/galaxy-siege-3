package engine.system
{
   public function randItemRemove(param1:Array) : *
   {
      var _loc3_:int = Math.floor(Math.random() * param1.length);
      var _loc2_:* = param1[_loc3_];
      param1.splice(_loc3_,1);
      return _loc2_;
   }
}

