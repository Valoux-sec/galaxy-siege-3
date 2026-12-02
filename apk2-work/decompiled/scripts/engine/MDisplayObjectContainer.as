package engine
{
   public class MDisplayObjectContainer extends MDisplayObject
   {
      
      public var childrens:Array;
      
      public function MDisplayObjectContainer()
      {
         super();
         childrens = [];
      }
      
      public function addChild(param1:MDisplayObject) : void
      {
         if(param1.parent)
         {
            param1.detachFromParent();
         }
         childrens.push(param1);
         param1.parent = this;
      }
      
      public function addChildAt(param1:MDisplayObject, param2:int) : void
      {
         if(param1.parent)
         {
            param1.detachFromParent();
         }
         childrens.splice(param2,0,param1);
         param1.parent = this;
      }
      
      public function addChildAfter2(param1:MDisplayObject, param2:MDisplayObject) : void
      {
         var _loc3_:int = childrens.indexOf(param2);
         addChildAt(param1,_loc3_ + 1);
      }
      
      public function addChildAfter(param1:MDisplayObject, param2:MDisplayObject) : void
      {
         var _loc3_:int = childrens.indexOf(param2);
         addChildAt(param1,_loc3_);
      }
      
      public function addChildFromLib(param1:String) : void
      {
         var _loc2_:MDisplayObject = Lib.loadObject(param1);
         addChild(_loc2_);
         if(_loc2_ is MDisplayObjectContainer)
         {
            (_loc2_ as MDisplayObjectContainer).recalcGlobalsRecursive();
         }
         else
         {
            _loc2_.recalcGlobals();
         }
      }
      
      public function recalcGlobalsRecursive() : void
      {
         recalcGlobals();
         for each(var _loc1_:MDisplayObject in childrens)
         {
            if(_loc1_ is MDisplayObjectContainer)
            {
               (_loc1_ as MDisplayObjectContainer).recalcGlobalsRecursive();
            }
            else
            {
               _loc1_.recalcGlobals();
            }
         }
      }
      
      internal function onShowRecursive() : void
      {
         onSceneShow();
         for each(var _loc1_:MDisplayObject in childrens)
         {
            if(_loc1_ is MDisplayObjectContainer)
            {
               (_loc1_ as MDisplayObjectContainer).onShowRecursive();
            }
            else
            {
               _loc1_.onSceneShow();
            }
         }
      }
      
      public function getChildrenAt(param1:int) : MDisplayObject
      {
         return childrens[param1];
      }
      
      public function getChildrenByName(param1:String) : MDisplayObject
      {
         for each(var _loc2_:MDisplayObject in childrens)
         {
            if(_loc2_.name === param1)
            {
               return _loc2_;
            }
         }
         return null;
      }
      
      public function getChildrenByNameRecursive(param1:String) : MDisplayObject
      {
         var _loc2_:MDisplayObject = getChildrenByName(param1);
         if(_loc2_)
         {
            return _loc2_;
         }
         for each(var _loc3_:MDisplayObject in childrens)
         {
            if(_loc3_ is MDisplayObjectContainer)
            {
               _loc2_ = (_loc3_ as MDisplayObjectContainer).getChildrenByNameRecursive(param1);
               if(_loc2_)
               {
                  return _loc2_;
               }
            }
         }
         return null;
      }
      
      override internal function updateInner() : void
      {
         update();
         if(parent)
         {
            updateChildsAndGlobalVars();
         }
      }
      
      internal function updateChildsAndGlobalVars() : void
      {
         var _loc1_:MDisplayObject = null;
         recalcGlobals();
         var _loc2_:int = 0;
         while(_loc2_ < childrens.length)
         {
            _loc1_ = childrens[_loc2_];
            _loc1_.updateInner();
            if(_loc1_.parent === this)
            {
               _loc2_++;
            }
         }
      }
      
      public function findChildren(param1:Class) : Array
      {
         var _loc6_:MDisplayObject = null;
         var _loc5_:Array = null;
         var _loc4_:int = 0;
         var _loc2_:Array = [];
         var _loc3_:Array = [this];
         while(_loc3_.length > 0)
         {
            if(_loc3_.length > 100)
            {
               throw new Error("owerflow");
            }
            _loc6_ = _loc3_.pop() as MDisplayObject;
            _loc5_ = (_loc6_ as MDisplayObjectContainer).childrens;
            _loc4_ = _loc5_.length - 1;
            while(_loc4_ >= 0)
            {
               _loc6_ = _loc5_[_loc4_] as MDisplayObject;
               if(_loc6_ is MDisplayObjectContainer)
               {
                  if((_loc6_ as MDisplayObjectContainer).childrens.length > 0)
                  {
                     _loc3_.push(_loc6_);
                  }
               }
               if(_loc6_ is param1)
               {
                  _loc2_.push(_loc6_);
               }
               _loc4_--;
            }
         }
         return _loc2_;
      }
      
      internal function giveAllChildsToParent() : void
      {
         var _loc1_:MDisplayObjectContainer = null;
         var _loc2_:MDisplayObject = null;
         if(this is MDisplayObjectContainer)
         {
            _loc1_ = this as MDisplayObjectContainer;
            while(_loc1_.childrens.length > 0)
            {
               _loc2_ = _loc1_.childrens[0];
               _loc1_.parent.addChild(_loc2_);
               _loc2_.linkNameToParent();
            }
         }
         remove();
      }
      
      override internal function removeAllChilds() : void
      {
         var _loc1_:MDisplayObject = null;
         while(childrens.length > 0)
         {
            _loc1_ = childrens.pop();
            _loc1_.detachFromParentInner();
            Lib.disposeObjectAndChildrens(_loc1_);
         }
      }
      
      final override internal function constructorInner() : void
      {
         super.constructorInner();
         for each(var _loc1_:MDisplayObject in childrens)
         {
            _loc1_.constructorInner();
         }
      }
      
      final internal function renderInner() : void
      {
         if(!visible_Global || alpha <= 0)
         {
            return;
         }
         render();
         for each(var _loc1_:MDisplayObject in childrens)
         {
            if(_loc1_ is MDisplayObjectContainer)
            {
               (_loc1_ as MDisplayObjectContainer).renderInner();
            }
            else
            {
               _loc1_.render();
            }
         }
      }
   }
}

