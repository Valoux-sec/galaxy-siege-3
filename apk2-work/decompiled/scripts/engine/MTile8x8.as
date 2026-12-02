package engine
{
   import engine.uk.co.bigroom.utils.ObjectPool;
   import flash.display.Bitmap;
   import flash.display.BitmapData;
   import flash.display.Sprite;
   import flash.display3D.Context3D;
   import flash.display3D.VertexBuffer3D;
   import flash.geom.Point;
   import flash.geom.Rectangle;
   import flash.utils.Dictionary;
   
   public class MTile8x8 extends MSprite
   {
      
      private static var curV:int;
      
      private static var context:*;
      
      private static var buffer:Vector.<Number>;
      
      private static var indexBuffer:Vector.<uint>;
      
      private static var i_buffer:*;
      
      private static var softwareTilesets:Dictionary;
      
      private static var tmp:int;
      
      private static var tiles8x8spool:Array = [];
      
      private static var allTiles8x8:Array = [];
      
      private static var zeroPoint:Point = new Point();
      
      private static var srect:Rectangle = new Rectangle();
      
      public var map:Vector.<Vector.<int>>;
      
      private var trisCount:int;
      
      private var wTextureTilesCount:int;
      
      private var v_buffer:*;
      
      private var needRefresh:Boolean = false;
      
      private var w_t8:Number;
      
      private var h_t8:Number;
      
      private var softwareSprites:Vector.<Vector.<Bitmap>>;
      
      private var softwareContainer:Sprite;
      
      public var tileW:Number;
      
      public var tileH:Number;
      
      public var wField:Number;
      
      public var hField:Number;
      
      private var textureTileW:Number;
      
      private var textureTileH:Number;
      
      public function MTile8x8()
      {
         var _loc1_:int = 0;
         var _loc2_:int = 0;
         super();
         allTiles8x8.push(this);
         r = 0;
         alpha = 1;
         map = new Vector.<Vector.<int>>(8,true);
         _loc1_ = 0;
         while(_loc1_ < 8)
         {
            map[_loc1_] = new Vector.<int>(8,true);
            _loc2_ = 0;
            while(_loc2_ < 8)
            {
               map[_loc1_][_loc2_] = -1;
               _loc2_++;
            }
            _loc1_++;
         }
      }
      
      public static function allocate(param1:MTileGrid) : MTile8x8
      {
         var _loc2_:MTile8x8 = null;
         if(tiles8x8spool.length > 0)
         {
            _loc2_ = tiles8x8spool.pop();
         }
         else
         {
            _loc2_ = ObjectPool.getObject(MTile8x8);
         }
         _loc2_.parent = param1;
         _loc2_.wTextureTilesCount = param1.currentPic.textureW * 2 / (param1.tileW + param1.wField * 2);
         _loc2_.tileW = param1.tileW;
         _loc2_.tileH = param1.tileH;
         _loc2_.wField = param1.wField;
         _loc2_.hField = param1.hField;
         _loc2_.textureTileW = (param1.tileW + param1.wField * 2) / param1.currentPic.textureW / 2;
         _loc2_.textureTileH = (param1.tileH + param1.hField * 2) / param1.currentPic.textureH / 2;
         return _loc2_;
      }
      
      internal static function initContext() : void
      {
         var _loc3_:int = 0;
         var _loc1_:int = 0;
         var _loc4_:int = 0;
         if(true || MEngine.hardware)
         {
            context = Context.context;
            if(!indexBuffer)
            {
               indexBuffer = new Vector.<uint>(384,true);
               _loc3_ = 0;
               _loc1_ = 0;
               _loc4_ = 0;
               while(_loc4_ < 64)
               {
                  indexBuffer[_loc3_++] = _loc1_ + 2;
                  indexBuffer[_loc3_++] = _loc1_ + 1;
                  indexBuffer[_loc3_++] = _loc1_ + 0;
                  indexBuffer[_loc3_++] = _loc1_ + 1;
                  indexBuffer[_loc3_++] = _loc1_ + 2;
                  indexBuffer[_loc3_++] = _loc1_ + 3;
                  _loc1_ += 4;
                  _loc4_++;
               }
            }
            i_buffer = Context.createIndexBuffer(384);
            i_buffer.uploadFromVector(indexBuffer,0,384);
            tiles8x8spool.length = 0;
            for each(var _loc2_:MTile8x8 in allTiles8x8)
            {
               if(_loc2_.parent)
               {
                  _loc2_.createContextResources();
               }
            }
         }
      }
      
      override public function recalcGlobals() : void
      {
         super.recalcGlobals();
         currentPic = (parent as MTileGrid).currentPic;
         w_t8 = 8 * tileW;
         h_t8 = 8 * tileH;
         w_Global = 4 * tileW;
         h_Global = 4 * tileH;
      }
      
      public function dispose() : void
      {
         parent = null;
         tiles8x8spool.push(this);
         clear();
      }
      
      public function setTile(param1:int, param2:int, param3:int) : void
      {
         needRefresh ||= map[param1][param2] != param3;
         map[param1][param2] = param3;
      }
      
      public function clear() : void
      {
         var _loc1_:int = 0;
         var _loc2_:int = 0;
         _loc1_ = 0;
         while(_loc1_ < map.length)
         {
            _loc2_ = 0;
            while(_loc2_ < map[0].length)
            {
               map[_loc1_][_loc2_] = -1;
               _loc2_++;
            }
            _loc1_++;
         }
         needRefresh = true;
      }
      
      private function createContextResources() : void
      {
         var _loc8_:int = 0;
         var _loc1_:Vector.<BitmapData> = undefined;
         var _loc3_:int = 0;
         var _loc5_:int = 0;
         var _loc9_:int = 0;
         var _loc10_:int = 0;
         var _loc4_:Number = NaN;
         var _loc6_:Number = NaN;
         var _loc7_:BitmapData = null;
         var _loc2_:Bitmap = null;
         if(true || MEngine.hardware)
         {
            buffer = new Vector.<Number>(1024,true);
            _loc8_ = 0;
            while(_loc8_ < buffer.length)
            {
               buffer[_loc8_] = 0;
               _loc8_++;
            }
            v_buffer = Context.createVertexBuffer(256,4);
            (v_buffer as VertexBuffer3D).uploadFromVector(buffer,0,256);
         }
         else
         {
            if(!softwareTilesets)
            {
               softwareTilesets = new Dictionary(false);
            }
            if(!softwareTilesets[currentPic])
            {
               softwareTilesets[currentPic] = [];
               _loc3_ = 1 / textureTileW;
               _loc5_ = 1 / textureTileH;
               _loc1_ = new Vector.<BitmapData>(_loc3_ * _loc5_,true);
               _loc9_ = 0;
               while(_loc9_ < _loc5_)
               {
                  _loc10_ = 0;
                  while(_loc10_ < _loc3_)
                  {
                     _loc4_ = currentPic.b.width * textureTileW;
                     _loc6_ = currentPic.b.height * textureTileH;
                     srect.left = _loc10_ * _loc4_;
                     srect.top = _loc9_ * _loc6_;
                     srect.width = _loc4_;
                     srect.height = _loc6_;
                     _loc7_ = new BitmapData(_loc4_,_loc6_);
                     _loc7_.copyPixels(currentPic.b,srect,zeroPoint);
                     softwareTilesets[currentPic][int(_loc10_ + _loc9_ * _loc3_)] = _loc7_;
                     _loc10_++;
                  }
                  _loc9_++;
               }
            }
            softwareContainer = new Sprite();
            softwareSprites = new Vector.<Vector.<Bitmap>>(8,true);
            _loc9_ = 0;
            while(_loc9_ < 8)
            {
               softwareSprites[_loc9_] = new Vector.<Bitmap>(8,true);
               _loc10_ = 0;
               while(_loc10_ < 8)
               {
                  _loc2_ = new Bitmap();
                  softwareContainer.addChild(_loc2_);
                  softwareSprites[_loc9_][_loc10_] = _loc2_;
                  _loc10_++;
               }
               _loc9_++;
            }
         }
         needRefresh = true;
      }
      
      override public function render() : void
      {
         if(true || MEngine.hardware)
         {
            if(needRefresh || !v_buffer)
            {
               updateView();
            }
            if(trisCount > 0)
            {
               render3D();
            }
            else
            {
               detachFromGrid();
            }
         }
         else
         {
            if(needRefresh)
            {
               updateView();
            }
            if(trisCount > 0)
            {
               softwareContainer.x = x_Global;
               softwareContainer.y = y_Global;
               softwareContainer.rotation = r_Global * 57.29577951308232;
               SoftwareR.renderSprite(softwareContainer);
            }
            else
            {
               detachFromGrid();
            }
         }
      }
      
      private function detachFromGrid() : void
      {
         var _loc1_:MTileGrid = parent as MTileGrid;
         _loc1_.tiles[int(y / h_t8)][int(x / w_t8)] = null;
         dispose();
      }
      
      public function updateView() : void
      {
         var _loc2_:Number = NaN;
         var _loc3_:Number = NaN;
         var _loc4_:Number = NaN;
         var _loc5_:Number = NaN;
         var _loc7_:int = 0;
         var _loc6_:int = 0;
         var _loc1_:Bitmap = null;
         trisCount = 0;
         curV = 0;
         if(true || MEngine.hardware)
         {
            if(!v_buffer)
            {
               createContextResources();
            }
            _loc7_ = 0;
            while(_loc7_ < 8)
            {
               _loc6_ = 0;
               while(_loc6_ < 8)
               {
                  tmp = map[_loc6_][_loc7_];
                  if(tmp >= 0)
                  {
                     _loc4_ = (_loc6_ - 4) * tileW - wField;
                     _loc5_ = (4 - _loc7_) * tileH + hField;
                     _loc2_ = tmp % wTextureTilesCount * textureTileW;
                     _loc3_ = int(tmp / wTextureTilesCount) * textureTileH;
                     buffer[curV++] = _loc4_;
                     buffer[curV++] = _loc5_;
                     buffer[curV++] = _loc2_;
                     buffer[curV++] = _loc3_;
                     buffer[curV++] = _loc4_;
                     buffer[curV++] = _loc5_ - tileH - hField * 2;
                     buffer[curV++] = _loc2_;
                     buffer[curV++] = _loc3_ + textureTileH;
                     _loc4_ += tileW + wField * 2;
                     _loc2_ += textureTileW;
                     buffer[curV++] = _loc4_;
                     buffer[curV++] = _loc5_;
                     buffer[curV++] = _loc2_;
                     buffer[curV++] = _loc3_;
                     buffer[curV++] = _loc4_;
                     buffer[curV++] = _loc5_ - tileH - hField * 2;
                     buffer[curV++] = _loc2_;
                     buffer[curV++] = _loc3_ + textureTileH;
                     trisCount += 2;
                  }
                  _loc6_++;
               }
               _loc7_++;
            }
            (v_buffer as VertexBuffer3D).uploadFromVector(buffer,0,trisCount * 2);
         }
         else
         {
            if(!softwareSprites || !softwareTilesets || !softwareTilesets[currentPic])
            {
               createContextResources();
            }
            _loc7_ = 0;
            while(_loc7_ < 8)
            {
               _loc6_ = 0;
               while(_loc6_ < 8)
               {
                  tmp = map[_loc6_][_loc7_];
                  _loc1_ = softwareSprites[_loc6_][_loc7_];
                  _loc1_.x = (_loc6_ - 4) * tileW - wField;
                  _loc1_.y = (_loc7_ - 4) * tileH - hField;
                  if(tmp < 0)
                  {
                     if(_loc1_.parent)
                     {
                        softwareContainer.removeChild(_loc1_);
                     }
                  }
                  else
                  {
                     _loc1_.bitmapData = softwareTilesets[currentPic][tmp];
                     softwareContainer.addChild(_loc1_);
                  }
                  _loc6_++;
               }
               _loc7_++;
            }
            trisCount = softwareContainer.numChildren * 2;
         }
         needRefresh = false;
      }
      
      private function render3D() : void
      {
         sprite_const[0] = x_Global;
         sprite_const[1] = y_Global;
         sprite_const[2] = 1;
         sprite_const[3] = -1;
         sprite_const[4] = parent.sin_Global;
         sprite_const[5] = parent.cos_Global;
         sprite_const[6] = alpha_Global;
         var _loc1_:Context3D = context as Context3D;
         _loc1_.setProgramConstantsFromVector("vertex",24,sprite_const);
         _loc1_.setVertexBufferAt(0,v_buffer,0,"float2");
         _loc1_.setVertexBufferAt(1,v_buffer,2,"float2");
         _loc1_.drawTriangles(i_buffer,0,trisCount);
         Context.currentVB = -1;
      }
   }
}

