package
{
   import engine.system.stepTo;
   import gameObjects.Module;
   
   public class Node
   {
      
      private static var map:Array;
      
      public static var all:Array = [];
      
      public var X:Number;
      
      public var Y:Number;
      
      public var module:Module;
      
      public var flag:Boolean;
      
      public var linked:Boolean;
      
      public var distance:int;
      
      public var distanceL:int;
      
      public var up:Node;
      
      public var down:Node;
      
      public var left:Node;
      
      public var right:Node;
      
      public function Node()
      {
         super();
         all.push(this);
      }
      
      public static function init(param1:int, param2:int) : void
      {
         var _loc3_:int = 0;
         var _loc4_:int = 0;
         var _loc5_:Node = null;
         if(!map)
         {
            map = [];
            _loc3_ = 0;
            while(_loc3_ < param1)
            {
               map[_loc3_] = [];
               _loc4_ = 0;
               while(_loc4_ < param2)
               {
                  _loc5_ = new Node();
                  map[_loc3_][_loc4_] = _loc5_;
                  _loc5_.X = _loc3_;
                  _loc5_.Y = _loc4_;
                  _loc4_++;
               }
               _loc3_++;
            }
            _loc3_ = 0;
            while(_loc3_ < param1)
            {
               _loc4_ = 0;
               while(_loc4_ < param2)
               {
                  _loc5_ = getNode(_loc3_,_loc4_);
                  _loc5_.up = getNode(_loc3_,_loc4_ - 1);
                  _loc5_.down = getNode(_loc3_,_loc4_ + 1);
                  _loc5_.left = getNode(_loc3_ - 1,_loc4_);
                  _loc5_.right = getNode(_loc3_ + 1,_loc4_);
                  _loc4_++;
               }
               _loc3_++;
            }
         }
         else
         {
            clear();
         }
      }
      
      public static function getNode(param1:int, param2:int) : Node
      {
         var _loc3_:Array = map[param1];
         if(_loc3_)
         {
            return _loc3_[param2];
         }
         return null;
      }
      
      public static function clear() : void
      {
         for each(var _loc1_:Node in all)
         {
            _loc1_.linked = false;
            _loc1_.module = null;
         }
      }
      
      public static function unflagAll() : void
      {
         for each(var _loc1_:Node in all)
         {
            _loc1_.flag = false;
         }
      }
      
      public function neibCode() : int
      {
         var _loc1_:int = 0;
         if(right && right.linked)
         {
            _loc1_ += 1;
         }
         if(up && up.linked)
         {
            _loc1_ += 2;
         }
         if(left && left.linked)
         {
            _loc1_ += 4;
         }
         if(down && down.linked)
         {
            _loc1_ += 8;
         }
         return _loc1_;
      }
      
      public function findLinked() : void
      {
         linked = true;
         flag = true;
         if(up && !up.flag && (up.module || up.linked))
         {
            up.linked = true;
            up.findLinked();
         }
         if(down && !down.flag && (down.module || down.linked))
         {
            down.linked = true;
            down.findLinked();
         }
         if(left && !left.flag && (left.module || left.linked))
         {
            left.linked = true;
            left.findLinked();
         }
         if(right && !right.flag && (right.module || right.linked))
         {
            right.linked = true;
            right.findLinked();
         }
      }
      
      public function linkToClosest() : void
      {
         var _loc2_:int = 0;
         var _loc3_:Node = getNode(X - 1,Y - 1);
         if(_loc3_ && _loc3_.linked)
         {
            up.linked = true;
            linked = true;
            return;
         }
         _loc3_ = getNode(X - 1,Y + 1);
         if(_loc3_ && _loc3_.linked)
         {
            linked = true;
            left.linked = true;
            return;
         }
         _loc3_ = getNode(X + 1,Y - 1);
         if(_loc3_ && _loc3_.linked)
         {
            linked = true;
            up.linked = true;
            return;
         }
         _loc3_ = getNode(X + 1,Y + 1);
         if(_loc3_ && _loc3_.linked)
         {
            linked = true;
            right.linked = true;
            return;
         }
         var _loc1_:int = 2;
         while(_loc1_ < 9)
         {
            _loc2_ = 0;
            while(_loc2_ <= _loc1_)
            {
               _loc3_ = getNode(X - (_loc1_ - _loc2_),Y + _loc2_);
               if(_loc3_ && _loc3_.linked)
               {
                  linkDirectly(_loc3_);
                  return;
               }
               _loc3_ = getNode(X + (_loc1_ - _loc2_),Y + _loc2_);
               if(_loc3_ && _loc3_.linked)
               {
                  linkDirectly(_loc3_);
                  return;
               }
               _loc3_ = getNode(X - (_loc1_ - _loc2_),Y - _loc2_);
               if(_loc3_ && _loc3_.linked)
               {
                  linkDirectly(_loc3_);
                  return;
               }
               _loc3_ = getNode(X + (_loc1_ - _loc2_),Y - _loc2_);
               if(_loc3_ && _loc3_.linked)
               {
                  linkDirectly(_loc3_);
                  return;
               }
               _loc2_++;
            }
            _loc1_++;
         }
      }
      
      private function linkDirectly(param1:Node) : void
      {
         var _loc2_:int = X;
         var _loc3_:int = Y;
         while(_loc2_ != param1.X)
         {
            Node.getNode(_loc2_,_loc3_).linked = true;
            _loc2_ = stepTo(_loc2_,param1.X,1);
         }
         while(_loc3_ != param1.Y)
         {
            Node.getNode(_loc2_,_loc3_).linked = true;
            _loc3_ = stepTo(_loc3_,param1.Y,1);
         }
      }
   }
}

