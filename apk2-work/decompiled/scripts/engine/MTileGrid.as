package engine
{
   import engine.system.MT;
   import flash.display3D.Context3D;
   
   public class MTileGrid extends MDisplayObjectContainer
   {
      
      public static var renderMode:String = "T";
      
      public var map:Vector.<Vector.<int>>;
      
      internal var tiles:Vector.<Vector.<MTile8x8>>;
      
      public var W:int = 25;
      
      public var H:int = 25;
      
      private var curimagei:int = -1;
      
      internal var currentPic:MTexture;
      
      public var tileW:Number = 80;
      
      public var tileH:Number = 80;
      
      public var wField:Number = 24;
      
      public var hField:Number = 24;
      
      public function MTileGrid()
      {
         var _loc3_:int = 0;
         super();
         var _loc1_:int = 16;
         var _loc2_:int = 16;
         tiles = new Vector.<Vector.<MTile8x8>>(_loc2_,true);
         _loc3_ = 0;
         while(_loc3_ < _loc2_)
         {
            tiles[_loc3_] = new Vector.<MTile8x8>(_loc1_,true);
            _loc3_++;
         }
      }
      
      public static function mapToXML(param1:Vector.<Vector.<int>>) : String
      {
         var _loc4_:int = int(param1[0].length);
         var _loc3_:String = param1.length.toString() + "," + _loc4_.toString() + ",";
         for each(var _loc2_:Vector.<int> in param1)
         {
            for each(var _loc5_:int in _loc2_)
            {
               if(_loc5_ >= 0)
               {
                  _loc3_ += _loc5_ + ",";
               }
               else
               {
                  _loc3_ += ",";
               }
            }
         }
         return _loc3_;
      }
      
      public static function mapFromXML(param1:Object) : Vector.<Vector.<int>>
      {
         var _loc8_:int = 0;
         var _loc5_:Vector.<int> = undefined;
         var _loc9_:int = 0;
         var _loc4_:String = param1["t"];
         var _loc3_:Array = _loc4_.split(",");
         var _loc6_:int = _loc3_.shift();
         var _loc7_:int = _loc3_.shift();
         var _loc2_:Vector.<Vector.<int>> = new Vector.<Vector.<int>>(_loc6_,true);
         _loc8_ = 0;
         while(_loc8_ < _loc6_)
         {
            _loc5_ = new Vector.<int>(_loc7_,true);
            _loc2_[_loc8_] = _loc5_;
            _loc9_ = 0;
            while(_loc9_ < _loc7_)
            {
               _loc4_ = _loc3_.shift();
               if(_loc4_.length > 0)
               {
                  _loc5_[_loc9_] = parseInt(_loc4_);
               }
               else
               {
                  _loc5_[_loc9_] = -1;
               }
               _loc9_++;
            }
            _loc8_++;
         }
         return _loc2_;
      }
      
      public static function cloneMap(param1:Vector.<Vector.<int>>) : Vector.<Vector.<int>>
      {
         var _loc5_:int = 0;
         var _loc3_:Vector.<int> = undefined;
         var _loc6_:int = 0;
         var _loc2_:Vector.<Vector.<int>> = new Vector.<Vector.<int>>(param1.length,true);
         var _loc4_:int = int(param1[0].length);
         _loc5_ = 0;
         while(_loc5_ < param1.length)
         {
            _loc3_ = new Vector.<int>(_loc4_,true);
            _loc2_[_loc5_] = _loc3_;
            _loc6_ = 0;
            while(_loc6_ < _loc4_)
            {
               _loc3_[_loc6_] = param1[_loc5_][_loc6_];
               _loc6_++;
            }
            _loc5_++;
         }
         return _loc2_;
      }
      
      final public function get image() : int
      {
         return curimagei;
      }
      
      final public function set image(param1:int) : void
      {
         if(curimagei != param1)
         {
            curimagei = param1;
            currentPic = MT.getAnim(param1)[0];
            if(!currentPic)
            {
               currentPic = MT.getAnim(0)[0];
            }
         }
      }
      
      public function getTile(param1:int, param2:int) : int
      {
         return map[param1][param2];
      }
      
      public function setTile(param1:int, param2:int, param3:int) : void
      {
         var _loc4_:MTile8x8 = null;
         try
         {
            map[param1][param2] = param3;
            _loc4_ = getTile8x8(param1,param2);
            _loc4_.setTile(param1 % 8,param2 % 8,param3);
         }
         catch(e:Error)
         {
         }
      }
      
      private function getTile8x8(param1:int, param2:int) : MTile8x8
      {
         param1 /= 8;
         param2 /= 8;
         var _loc3_:MTile8x8 = tiles[param2][param1];
         if(!_loc3_)
         {
            _loc3_ = MTile8x8.allocate(this);
            _loc3_.x = (param1 * 8 + 4) * _loc3_.tileW;
            _loc3_.y = (param2 * 8 + 4) * _loc3_.tileH;
            tiles[param2][param1] = _loc3_;
         }
         return _loc3_;
      }
      
      public function setMap(param1:Vector.<Vector.<int>>) : void
      {
         if(param1)
         {
            W = param1.length;
            H = param1[0].length;
            map = cloneMap(param1);
            renewAllMap();
         }
      }
      
      override public function destructor() : void
      {
         var _loc3_:int = 0;
         var _loc4_:int = 0;
         var _loc1_:int = (W - 1) / 8 + 1;
         var _loc2_:int = (H - 1) / 8 + 1;
         _loc3_ = 0;
         while(_loc3_ < _loc2_)
         {
            _loc4_ = 0;
            while(_loc4_ < _loc1_)
            {
               if(tiles[_loc3_][_loc4_])
               {
                  tiles[_loc3_][_loc4_].dispose();
                  tiles[_loc3_][_loc4_] = null;
               }
               _loc4_++;
            }
            _loc3_++;
         }
      }
      
      override public function constructor() : void
      {
         renewAllMap();
      }
      
      private function set3Dcontext() : void
      {
         var _loc1_:Context3D = Context.context as Context3D;
         _loc1_.setTextureAt(0,currentPic.t);
         if(Context.currentPROGRAMM != 12)
         {
            MSprite.setSpriteProgramm();
         }
      }
      
      public function renewAllMap() : void
      {
         var _loc3_:Vector.<Vector.<int>> = undefined;
         var _loc1_:int = 0;
         var _loc2_:int = 0;
         if(!map || W != map.length || H != map[0].length)
         {
            _loc3_ = map;
            map = new Vector.<Vector.<int>>(W,true);
            _loc1_ = 0;
            while(_loc1_ < W)
            {
               map[_loc1_] = new Vector.<int>(H,true);
               _loc2_ = 0;
               while(_loc2_ < H)
               {
                  map[_loc1_][_loc2_] = -1;
                  _loc2_++;
               }
               _loc1_++;
            }
            if(_loc3_)
            {
               _loc1_ = 0;
               while(_loc1_ < W)
               {
                  _loc2_ = 0;
                  while(_loc2_ < H)
                  {
                     try
                     {
                        map[_loc1_][_loc2_] = _loc3_[_loc1_][_loc2_];
                     }
                     catch(e:Error)
                     {
                     }
                     _loc2_++;
                  }
                  _loc1_++;
               }
            }
         }
         _loc1_ = 0;
         while(_loc1_ < W)
         {
            _loc2_ = 0;
            while(_loc2_ < H)
            {
               setTile(_loc1_,_loc2_,getTile(_loc1_,_loc2_));
               _loc2_++;
            }
            _loc1_++;
         }
      }
      
      public function clear() : void
      {
         var _loc1_:int = 0;
         var _loc2_:int = 0;
         _loc1_ = 0;
         while(_loc1_ < W)
         {
            _loc2_ = 0;
            while(_loc2_ < H)
            {
               setTile(_loc1_,_loc2_,-1);
               _loc2_++;
            }
            _loc1_++;
         }
      }
      
      override public function render() : void
      {
         if(true || MEngine.hardware)
         {
            set3Dcontext();
         }
         for each(var _loc2_:Vector.<MTile8x8> in tiles)
         {
            for each(var _loc1_:MTile8x8 in _loc2_)
            {
               if(_loc1_)
               {
                  _loc1_.recalcGlobals();
                  if(!_loc1_.outOfScreen())
                  {
                     _loc1_.render();
                  }
               }
            }
         }
      }
   }
}

