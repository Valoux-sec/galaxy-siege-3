package engine.system
{
   public function randItem(param1:Array) : *
   {
      var _loc2_:int = Math.floor(Math.random() * param1.length);
      return param1[_loc2_];
   }
}

