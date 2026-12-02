package engine
{
   import avmplus.getQualifiedClassName;
   import flash.geom.Point;
   
   public class MDisplayObject
   {
      
      private static var tmp:Number;
      
      private static var lx:Number;
      
      private static var ly:Number;
      
      public var name:String;
      
      public var x:Number;
      
      public var y:Number;
      
      public var r:Number;
      
      public var alpha:Number;
      
      public var visible:Boolean;
      
      public var scale:Number = 1;
      
      public var midX:Number;
      
      public var midY:Number;
      
      public var scaleX:Number;
      
      public var scaleY:Number;
      
      public var parent:MDisplayObjectContainer;
      
      public var x_Global:Number;
      
      public var y_Global:Number;
      
      public var r_Global:Number;
      
      public var sin_Global:Number;
      
      public var cos_Global:Number;
      
      public var w_Global:Number;
      
      public var h_Global:Number;
      
      public var alpha_Global:Number;
      
      public var visible_Global:Boolean;
      
      public var scale_Global:Number;
      
      public function MDisplayObject()
      {
         super();
      }
      
      public function getNamesPath() : String
      {
         var _loc1_:String = "";
         var _loc2_:MDisplayObject = this;
         while(_loc2_)
         {
            _loc1_ = _loc2_.name + "(" + Lib.getClassName(_loc2_) + ")/ " + _loc1_;
            _loc2_ = _loc2_.parent;
         }
         return _loc1_;
      }
      
      public function findParent(param1:Class) : MDisplayObjectContainer
      {
         var _loc2_:MDisplayObjectContainer = parent;
         while(_loc2_)
         {
            if(_loc2_ is param1)
            {
               return _loc2_;
            }
            _loc2_ = _loc2_.parent;
         }
         return null;
      }
      
      internal function onSceneShow() : void
      {
      }
      
      internal function newPreConstruction() : void
      {
         x = 0;
         y = 0;
         r = 0;
         scale = 1;
         scaleX = 1;
         scaleY = 1;
         alpha = 1;
         visible = true;
         midX = 0;
         midY = 0;
         name = null;
      }
      
      public function constructor() : void
      {
      }
      
      internal function constructorInner() : void
      {
         x_Global = -100000;
         constructor();
      }
      
      public function linkNameToParent() : void
      {
         if(name)
         {
            try
            {
               parent[name] = this;
            }
            catch(e:Error)
            {
            }
         }
      }
      
      public function destructor() : void
      {
      }
      
      public function recalcGlobals() : void
      {
         if(parent)
         {
            x_Global = parent.x_Global + parent.cos_Global * x - parent.sin_Global * y;
            y_Global = parent.y_Global + parent.cos_Global * y + parent.sin_Global * x;
            r_Global = r + parent.r_Global;
            alpha_Global = alpha * parent.alpha_Global;
            scale_Global = scale * parent.scale_Global;
            visible_Global = visible && parent.visible_Global;
         }
         else
         {
            x_Global = x;
            y_Global = y;
            r_Global = r;
            alpha_Global = alpha;
            scale_Global = scale;
            visible_Global = visible;
         }
         sin_Global = Math.sin(r_Global) * scale_Global;
         cos_Global = Math.cos(r_Global) * scale_Global;
      }
      
      public function outOfScreen() : Boolean
      {
         tmp = Math.abs(w_Global) + Math.abs(h_Global);
         if(x_Global < -tmp)
         {
            return true;
         }
         if(y_Global < -tmp)
         {
            return true;
         }
         if(x_Global > 820 + tmp)
         {
            return true;
         }
         if(y_Global > 480 + tmp)
         {
            return true;
         }
         return false;
      }
      
      public function render() : void
      {
      }
      
      public function update() : void
      {
      }
      
      internal function updateInner() : void
      {
         update();
         recalcGlobals();
      }
      
      internal function removeAllChilds() : void
      {
      }
      
      final public function remove() : void
      {
         Lib.disposeObjectAndChildrens(this);
      }
      
      final internal function detachFromParentInner() : void
      {
         try
         {
            if(parent[name] === this)
            {
               parent[name] = null;
            }
         }
         catch(e:Error)
         {
         }
         parent = null;
      }
      
      final public function detachFromParent() : void
      {
         parent.childrens.splice(parent.childrens.indexOf(this),1);
         detachFromParentInner();
      }
      
      public function globalToLocal(param1:Number, param2:Number, param3:Point) : void
      {
         lx = param1 - x_Global;
         ly = param2 - y_Global;
         lx /= scale_Global;
         ly /= scale_Global;
         lx /= scale_Global;
         ly /= scale_Global;
         param3.x = lx * cos_Global + ly * sin_Global;
         param3.y = ly * cos_Global - lx * sin_Global;
      }
      
      public function toString() : String
      {
         return getQualifiedClassName(this) + "; " + name + "; x=" + int(x) + "; y=" + int(y);
      }
   }
}

