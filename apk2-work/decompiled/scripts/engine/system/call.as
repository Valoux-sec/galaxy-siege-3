package engine.system
{
   import engine.MDisplayObjectContainer;
   import flash.utils.getDefinitionByName;
   
   public function call(param1:String, param2:*) : *
   {
      var _loc3_:Array = null;
      var _loc4_:* = undefined;
      var _loc5_:int = 0;
      var _loc6_:String = null;
      try
      {
         _loc3_ = param1.split("␞");
         if(_loc3_[0] === "this")
         {
            _loc4_ = param2;
         }
         else
         {
            try
            {
               _loc4_ = getDefinitionByName(_loc3_[0]);
            }
            catch(e:Error)
            {
            }
         }
         _loc5_ = 1;
         while(_loc4_ && _loc5_ < _loc3_.length)
         {
            _loc6_ = _loc3_[_loc5_];
            if(_loc6_.charCodeAt(0) === 36)
            {
               _loc4_ = (_loc4_ as MDisplayObjectContainer).getChildrenByName(_loc6_.substr(1));
            }
            else
            {
               _loc4_ = _loc4_[_loc6_];
            }
            _loc5_++;
            if(_loc4_ is Function)
            {
               if(_loc5_ >= _loc3_.length)
               {
                  return _loc4_();
               }
               return _loc4_(_loc3_[_loc5_]);
            }
         }
      }
      catch(er:Error)
      {
         trace("Call error: " + param1 + "; " + er.getStackTrace());
      }
      return null;
   }
}

