package
{
   import engine.MTexture;
   import engine.reest.GreestRecord;
   import engine.reest.Reests;
   import engine.system.MT;
   import flash.display.BitmapData;
   import flash.display.MovieClip;
   import flash.filters.ColorMatrixFilter;
   import flash.utils.Dictionary;
   import gameObjects.ColorPicker;
   import gameObjects.Gun;
   import gameObjects.Module;
   
   public class Player
   {
      
      private static var table:Array;
      
      private static var gunAnim:Vector.<MTexture>;
      
      private static var moduleAnim:Vector.<MTexture>;
      
      private static var keyToFrame:Dictionary;
      
      private static var frameToKey:Dictionary;
      
      private static var keyToFrameM:Dictionary;
      
      private static var frameToKeyM:Dictionary;
      
      private static var moduleBaseClip:MovieClip;
      
      private static var moduleFireClip:MovieClip;
      
      private static var hpBarBG:Class;
      
      private static var _alien_details1:Class;
      
      private static var detailsSClass:Class;
      
      private static var detailsRocketClass:Class;
      
      private static var shootPoint:Number;
      
      private static var midPoint:Number;
      
      public static var SEED:int = Math.random() * 101010101;
      
      private static var rocketLauncherColors:ColorMatrixFilter = new ColorMatrixFilter(new Array(1,0.9,1,0,0,0.8,0.1,1,0,-20,0.7,0.1,1,0,-20,0,0,0,1,0));
      
      private static var rocketColor:ColorMatrixFilter = new ColorMatrixFilter(new Array(1,0.9,1,0,20,0.8,0.1,1,0,-30,0.7,0.1,1,0,-30,0,0,0,1,0));
      
      private static var laserColors:ColorMatrixFilter = new ColorMatrixFilter(new Array(0.5,0,1,0,-20,0.1,1,1,0,-20,1,1,1,0,-20,0,0,0,1,0));
      
      private static var plasmaColors:ColorMatrixFilter = new ColorMatrixFilter(new Array(0.1,1,1,0,-20,0.8,0.7,1,0,-20,0.3,0,1,0,-20,0,0,0,1,0));
      
      private static var riffleColors:ColorMatrixFilter = new ColorMatrixFilter(new Array(1,0.2,1,0,-20,0.5,0.1,1,0,-20,0.1,0,1,0,-20,0,0,0,1,0));
      
      private static var customColors:ColorMatrixFilter = new ColorMatrixFilter(new Array(0.25,0.7,1,0,-20,0.2,0.4,1,0,-20,0.3,0,1,0,-20,0,0,0,1,0));
      
      private static var shieldColor:ColorMatrixFilter = new ColorMatrixFilter(new Array(0.5,0,1,0,-30,0.5,0.8,1,0,-30,0.5,0.8,1,0,-30,0,0,0,1,0));
      
      private static var shieldColor2:ColorMatrixFilter = new ColorMatrixFilter(new Array(0.2,0,1,0,-30,0.4,1,1,0,-30,0.3,0.4,1,0,-30,0,0,0,1,0));
      
      private static var fuelColor:ColorMatrixFilter = new ColorMatrixFilter(new Array(0.3,0.5,1,0,-10,0.3,0.3,1,0,-10,0.3,0.1,1,0,-10,0,0,0,1,0));
      
      private static var cabinColor:ColorMatrixFilter = new ColorMatrixFilter(new Array(0.7,0.8,1,0,-20,0.7,0,1,0,-20,0.73,0.8,1,0,-20,0,0,0,1,0));
      
      private static var alienColor1:ColorMatrixFilter = new ColorMatrixFilter(new Array(0.6,1,1,0,0,0.1,0.3,1,0,0,0.1,0,1,0,0,0,0,0,1,0));
      
      private static var titleColors:ColorMatrixFilter = new ColorMatrixFilter(new Array(0.3,1,1,0,-10,0.3,0.7,1,0,-10,0.5,0.2,1,0,-10,0,0,0,1,0));
      
      public static var allShootPoints:Array = [];
      
      public static var allMidPoints:Array = [];
      
      public function Player()
      {
         super();
      }
      
      public static function initModilesTable() : void
      {
         table = [];
         var _loc1_:ParametersSet = new ParametersSet();
         table[10] = _loc1_;
         _loc1_.setPrice(3);
         _loc1_.setHP(12);
         _loc1_.setDelay(90);
         _loc1_.setBulletsCount(2,0.6);
         _loc1_.setDamage(1);
         _loc1_.setRange(135,0.7);
         _loc1_ = new ParametersSet();
         table[15] = _loc1_;
         _loc1_.setPrice(5);
         _loc1_.setRange(210,0.7);
         _loc1_.setDamage(1);
         _loc1_.setDelay(90);
         _loc1_.setHP(5);
         _loc1_ = new ParametersSet();
         table[30] = _loc1_;
         _loc1_.setPrice(7);
         _loc1_.setDamage(6);
         _loc1_.setHP(5);
         _loc1_.setRange(150,1);
         _loc1_.setDelay(250,0.6,0.6);
         _loc1_ = new ParametersSet();
         table[0] = _loc1_;
         _loc1_.setPrice(45);
         _loc1_.setHP(25);
         _loc1_ = new ParametersSet();
         table[1] = _loc1_;
         _loc1_.setPrice(5);
         _loc1_.setHP(7);
         _loc1_ = new ParametersSet();
         table[2] = _loc1_;
         _loc1_.setPrice(5);
         _loc1_.setHP(8);
         _loc1_ = new ParametersSet();
         table[3] = _loc1_;
         _loc1_.setPrice(5);
         _loc1_.setHP(6);
         _loc1_ = new ParametersSet();
         table[5] = _loc1_;
         _loc1_.setPrice(3);
         _loc1_.setFuel(5);
         _loc1_.setHP(4);
         _loc1_ = new ParametersSet();
         table[20] = _loc1_;
         _loc1_.setPrice(5);
         _loc1_.setHP(25,1,0.9);
         _loc1_.setRange(40,1.1,10);
         _loc1_ = new ParametersSet();
         table[40] = _loc1_;
         _loc1_.setPrice(90);
         _loc1_.setHP(600,1,0.9);
         _loc1_.setRange(80,1,10);
         _loc1_ = new ParametersSet();
         table[25] = _loc1_;
         _loc1_.setPrice(8,1,3);
         _loc1_.setCapacity(6,2,2.5);
         _loc1_.setRange(90,2,70);
         _loc1_.setHP(5);
         _loc1_ = new ParametersSet();
         table[35] = _loc1_;
         _loc1_.setPrice(14);
         _loc1_.setHP(10);
         _loc1_.setDelay(90);
         _loc1_.setBulletsCount(2,0.6);
         _loc1_.setDamage(2);
         _loc1_.setRange(180,0.7);
         _loc1_ = new ParametersSet();
         table[36] = _loc1_;
         _loc1_.setPrice(14);
         _loc1_.setDamage(10);
         _loc1_.setRange(220);
         _loc1_.setHP(20);
         _loc1_.setDelay(70);
         _loc1_.setBulletsCount(2,0.6);
      }
      
      public static function getModuleFrame(param1:int, param2:int, param3:int) : int
      {
         var _loc5_:Boolean = false;
         var _loc9_:ColorMatrixFilter = null;
         var _loc8_:* = null;
         var _loc11_:String = param1 + "-" + param3 + "-" + param2;
         if(_loc11_ in keyToFrameM)
         {
            return keyToFrameM[_loc11_];
         }
         Random.seed(param2 + param3);
         var _loc12_:int = 0;
         var _loc13_:int = int(moduleAnim.length);
         while(_loc12_ < _loc13_)
         {
            for each(var _loc6_:Module in Module.all)
            {
               if(_loc6_.animation == 51 && _loc6_.frame == _loc12_)
               {
                  _loc5_ = true;
                  break;
               }
            }
            if(!_loc5_)
            {
               break;
            }
            _loc5_ = false;
            _loc12_++;
         }
         delete keyToFrameM[frameToKeyM[_loc12_]];
         frameToKeyM[_loc12_] = _loc11_;
         keyToFrameM[_loc11_] = _loc12_;
         var _loc10_:Number = 0;
         var _loc7_:Boolean = false;
         switch(param1)
         {
            case 51:
               _loc9_ = cabinColor;
               _loc10_ = 0.05;
               break;
            case 52:
               _loc7_ = true;
               _loc9_ = shieldColor;
               _loc10_ = 0.07;
               break;
            case 138:
               _loc7_ = true;
               _loc9_ = shieldColor2;
               _loc10_ = 0.07;
               break;
            case 54:
               _loc7_ = true;
               _loc9_ = fuelColor;
               _loc10_ = 0.07;
               break;
            default:
               ColorPicker.calculateColor0_6(Random.rnd() * 6);
               _loc9_ = new ColorMatrixFilter(new Array(0.3 + 0.7 * Random.rnd(),ColorPicker.R,1,0,0,0.3 + 0.7 * Random.rnd(),ColorPicker.G,1,0,0,0.3 + 0.7 * Random.rnd(),ColorPicker.B,1,0,0,0,0,0,1,0));
         }
         var _loc4_:MovieClip = generateGun(param1,param3,_loc10_,_loc7_,_loc8_);
         _loc4_.addChild(new hpBarBG());
         Galaxy.aplyColorsToTexture(51,_loc9_,1,_loc12_,-1,new Array(moduleBaseClip,_loc4_));
         return _loc12_;
      }
      
      public static function resetAllFrames() : void
      {
         keyToFrame = new Dictionary();
         frameToKey = new Dictionary();
         keyToFrameM = new Dictionary();
         frameToKeyM = new Dictionary();
      }
      
      public static function getGunTextureFrame(param1:int, param2:int, param3:int) : int
      {
         var _loc5_:Boolean = false;
         var _loc7_:ColorMatrixFilter = null;
         var _loc8_:Class = null;
         var _loc9_:String = param1 + "-" + param3 + "-" + param2;
         if(_loc9_ in keyToFrame)
         {
            return keyToFrame[_loc9_];
         }
         var _loc10_:int = 0;
         var _loc11_:int = int(gunAnim.length);
         while(_loc10_ < _loc11_)
         {
            for each(var _loc6_:Gun in Gun.all)
            {
               if(_loc6_.frame == _loc10_)
               {
                  _loc5_ = true;
                  break;
               }
            }
            if(!_loc5_)
            {
               break;
            }
            _loc5_ = false;
            _loc10_++;
         }
         delete keyToFrame[frameToKey[_loc10_]];
         frameToKey[_loc10_] = _loc9_;
         keyToFrame[_loc9_] = _loc10_;
         switch(param1)
         {
            case 34:
               _loc7_ = rocketLauncherColors;
               break;
            case 39:
               _loc7_ = laserColors;
               break;
            case 37:
               _loc7_ = riffleColors;
               break;
            case 163:
               _loc7_ = plasmaColors;
               break;
            case 45:
               _loc7_ = customColors;
               break;
            case 41:
               _loc7_ = alienColor1;
               _loc8_ = _alien_details1;
               break;
            default:
               ColorPicker.calculateColor0_6(Random.rnd() * 6);
               _loc7_ = new ColorMatrixFilter(new Array(0.3 + 0.7 * Random.rnd(),ColorPicker.R,1,0,0,0.3 + 0.7 * Random.rnd(),ColorPicker.G,1,0,0,0.3 + 0.7 * Random.rnd(),ColorPicker.B,1,0,0,0,0,0,1,0));
         }
         Random.seed(param2);
         var _loc4_:MovieClip = generateGun(param1,param3,0.06,false,_loc8_);
         Galaxy.aplyColorsToTexture(45,_loc7_,1,_loc10_,-1,_loc4_,true,64,64);
         allShootPoints[_loc10_] = shootPoint;
         allMidPoints[_loc10_] = midPoint;
         return _loc10_;
      }
      
      public static function setModuleParameters(param1:Module) : void
      {
         if(table[param1.type])
         {
            (table[param1.type] as ParametersSet).getValues(param1);
         }
         else
         {
            param1.calculatePrice();
         }
      }
      
      public static function init() : void
      {
         initModilesTable();
         _alien_details1 = Galaxy.getClassByName("_alien_details1");
         detailsSClass = Galaxy.getClassByName("_ship_detail_s");
         detailsRocketClass = Galaxy.getClassByName("_rocket_details");
         hpBarBG = Galaxy.getClassByName("_hp_back_bg");
         moduleBaseClip = new (Galaxy.getClassByName("_module_base2"))();
         moduleFireClip = new (Galaxy.getClassByName("_module_fire"))();
         recreateTextures();
      }
      
      public static function recreateTextures(param1:Boolean = false) : void
      {
         var _loc4_:int = 0;
         var _loc3_:MovieClip = null;
         var _loc2_:MovieClip = null;
         gunAnim = MT.getAnim(45);
         moduleAnim = MT.getAnim(51);
         Random.seed(7);
         _loc4_ = 0;
         while(_loc4_ < 10)
         {
            _loc3_ = generateRocket(50,_loc4_);
            Galaxy.aplyColorsToTexture(50,rocketColor,2,_loc4_ * 2,-1,_loc3_,false,-1,-1,true);
            _loc2_ = _loc3_.getChildByName("body") as MovieClip;
            moduleFireClip.scaleX = _loc2_.scaleX;
            moduleFireClip.scaleY = _loc2_.scaleY;
            moduleFireClip.x = 32 - 7 * _loc2_.scaleX;
            moduleFireClip.y = 16;
            Galaxy.aplyColorsToTexture(50,rocketColor,2,_loc4_ * 2 + 1,-1,new Array(moduleFireClip,_loc3_));
            _loc4_++;
         }
         SEED = Math.random() * 100000;
         Random.seed(SEED);
         resetAllFrames();
         if(param1)
         {
            Module.repairContext();
         }
      }
      
      private static function generateGun(param1:int, param2:Number, param3:Number = 0, param4:Boolean = false, param5:Class = null) : MovieClip
      {
         var _loc21_:int = 0;
         var _loc24_:MovieClip = null;
         var _loc27_:int = 0;
         var _loc9_:Number = NaN;
         var _loc10_:Number = NaN;
         var _loc15_:Number = NaN;
         var _loc29_:Number = NaN;
         var _loc12_:Number = NaN;
         var _loc17_:Number = NaN;
         var _loc30_:int = 0;
         var _loc23_:MovieClip = null;
         var _loc25_:MovieClip = null;
         var _loc8_:MovieClip = null;
         var _loc6_:MovieClip = null;
         var _loc11_:GreestRecord = Reests.greest.items[param1];
         var _loc19_:MovieClip = new _loc11_.c();
         _loc21_ = 0;
         while(_loc21_ < _loc19_.numChildren)
         {
            _loc24_ = _loc19_.getChildAt(_loc21_) as MovieClip;
            if(_loc24_)
            {
               _loc24_.gotoAndStop(1 + Random.g() % _loc24_.totalFrames);
            }
            _loc21_++;
         }
         var _loc18_:MovieClip = _loc19_.getChildByName("body") as MovieClip;
         if(_loc18_)
         {
            _loc18_.scaleX = _loc18_.scaleY = 1 + Math.min(param2,11) * param3;
         }
         var _loc16_:int = param2 + 1;
         if(param2 > 11)
         {
            Random.seed(Random.g() + param2 * 17);
            _loc16_ = 11;
         }
         var _loc20_:Number = MT.midX[param1];
         midPoint = 0;
         if(!isNaN(_loc20_))
         {
            if(_loc18_)
            {
               _loc20_ *= _loc18_.scaleX;
            }
            midPoint = -_loc20_;
         }
         var _loc7_:BitmapData = new BitmapData(_loc11_.rect.width,_loc11_.rect.height,true,0);
         _loc7_.draw(_loc19_);
         var _loc14_:int = _loc7_.height / 2;
         var _loc13_:int = 0;
         while(_loc13_ < _loc7_.width && _loc7_.getPixel32(_loc13_,_loc14_) == 0)
         {
            _loc13_++;
         }
         var _loc28_:Number = _loc13_ + 1;
         _loc13_ = _loc7_.width - 1;
         while(_loc13_ >= 0 && _loc7_.getPixel32(_loc13_,_loc14_) == 0)
         {
            _loc13_--;
         }
         var _loc22_:Number = _loc13_ - 1;
         var _loc26_:Number = _loc22_ - _loc28_;
         if(param4)
         {
            _loc26_ /= 2;
            _loc22_ = _loc11_.rect.width / 2;
         }
         else
         {
            shootPoint = _loc22_ - _loc11_.rect.width / 2;
         }
         if(!param5)
         {
            param5 = detailsSClass;
         }
         while(_loc16_ > 0)
         {
            if(param4)
            {
               _loc27_ = 1;
            }
            else
            {
               _loc27_ = Random.g() % 50;
               _loc27_ *= _loc27_;
               _loc27_ = 1 + _loc27_ / 833;
            }
            _loc9_ = 0.9 + Random.rnd() * 0.2;
            _loc10_ = _loc9_ = _loc9_ * (1 + Math.min(param2,11) * param3 / 5);
            _loc15_ = Random.rnd() * 20 + 5;
            _loc29_ = -9 + Random.rnd() * 4;
            _loc12_ = _loc28_ + Random.rnd() * _loc26_;
            _loc17_ = 3 + Random.rnd() * 6;
            _loc30_ = Random.g();
            while(_loc27_ > 0)
            {
               _loc23_ = new param5();
               _loc25_ = new param5();
               _loc23_.gotoAndStop(_loc30_ % _loc23_.totalFrames + 1);
               _loc25_.gotoAndStop(_loc30_ % _loc25_.totalFrames + 1);
               _loc25_.scaleX = _loc10_;
               _loc25_.scaleY = _loc9_;
               _loc23_.scaleX = _loc10_;
               _loc23_.scaleY = -_loc9_;
               _loc25_.x = _loc12_;
               _loc25_.y = _loc11_.rect.height / 2;
               _loc23_.x = _loc25_.x;
               _loc23_.y = _loc25_.y;
               _loc23_.rotation = _loc15_;
               _loc25_.rotation = -_loc23_.rotation;
               while(_loc7_.getPixel32(_loc23_.x,_loc23_.y) > 0)
               {
                  _loc25_.y -= 1;
                  _loc23_.y += 1;
               }
               _loc19_.addChild(_loc23_);
               _loc19_.addChild(_loc25_);
               if(param4)
               {
                  _loc8_ = new detailsSClass();
                  _loc6_ = new detailsSClass();
                  _loc8_.gotoAndStop(_loc30_ % _loc8_.totalFrames + 1);
                  _loc6_.gotoAndStop(_loc30_ % _loc6_.totalFrames + 1);
                  _loc6_.scaleX = -_loc25_.scaleX;
                  _loc6_.scaleY = _loc25_.scaleY;
                  _loc8_.scaleX = -_loc23_.scaleX;
                  _loc8_.scaleY = _loc23_.scaleY;
                  _loc6_.x = _loc11_.rect.width - _loc25_.x;
                  _loc6_.y = _loc25_.y;
                  _loc8_.x = _loc11_.rect.width - _loc25_.x;
                  _loc8_.y = _loc23_.y;
                  _loc8_.rotation = -_loc23_.rotation;
                  _loc6_.rotation = -_loc25_.rotation;
                  _loc19_.addChild(_loc8_);
                  _loc19_.addChild(_loc6_);
               }
               _loc9_ *= 0.9;
               _loc15_ += _loc29_;
               _loc12_ += _loc17_ * _loc9_;
               if(_loc12_ > _loc22_)
               {
                  break;
               }
               _loc27_--;
            }
            _loc16_--;
         }
         _loc7_.dispose();
         return _loc19_;
      }
      
      private static function generateRocket(param1:int, param2:Number) : MovieClip
      {
         var _loc5_:Number = NaN;
         var _loc14_:Number = NaN;
         var _loc13_:Number = NaN;
         var _loc16_:int = 0;
         var _loc8_:MovieClip = null;
         var _loc10_:MovieClip = null;
         var _loc9_:GreestRecord = Reests.greest.items[param1];
         var _loc4_:MovieClip = new _loc9_.c();
         var _loc7_:MovieClip = _loc4_.getChildByName("body") as MovieClip;
         _loc7_.scaleX = Math.min(param2,11) * 0.08 + 1;
         _loc7_.scaleY = Math.min(param2,11) * 0.08 + 1;
         var _loc15_:int = param2 / 2 + 1;
         if(param2 > 11)
         {
            Random.seed(Random.g() + param2 * 17);
            _loc15_ = 11;
         }
         var _loc3_:BitmapData = new BitmapData(_loc9_.rect.width,_loc9_.rect.height,true,0);
         _loc3_.draw(_loc4_,_loc4_.transform.matrix);
         var _loc12_:Number = -6 * _loc4_.scaleX + 32;
         var _loc6_:Number = 7 * _loc4_.scaleX + 32;
         var _loc11_:Number = _loc6_ - _loc12_;
         while(_loc15_ > 0)
         {
            _loc5_ = 0.8 + Random.rnd() * 0.2 * _loc7_.scaleX;
            _loc14_ = Random.rnd() * 10;
            _loc13_ = _loc12_ + Random.rnd() * _loc11_;
            _loc16_ = Random.g();
            _loc8_ = new detailsRocketClass();
            _loc10_ = new detailsRocketClass();
            _loc8_.gotoAndStop(_loc16_ % _loc8_.totalFrames + 1);
            _loc10_.gotoAndStop(_loc16_ % _loc10_.totalFrames + 1);
            _loc10_.scaleX = _loc5_;
            _loc10_.scaleY = -_loc5_;
            _loc8_.scaleX = _loc5_;
            _loc8_.scaleY = _loc5_;
            _loc10_.x = _loc13_;
            _loc10_.y = _loc9_.rect.height / 2;
            _loc8_.x = _loc10_.x;
            _loc8_.y = _loc10_.y;
            _loc8_.rotation = _loc14_;
            _loc10_.rotation = -_loc8_.rotation;
            while(_loc3_.getPixel32(_loc8_.x,_loc8_.y) > 0)
            {
               _loc10_.y -= 1;
               _loc8_.y += 1;
            }
            _loc4_.addChild(_loc8_);
            _loc4_.addChild(_loc10_);
            _loc15_--;
         }
         _loc3_.dispose();
         return _loc4_;
      }
      
      public static function makeLetter(param1:int) : void
      {
         var _loc4_:int = 0;
         var _loc8_:MovieClip = null;
         var _loc12_:int = 0;
         var _loc5_:Number = NaN;
         var _loc17_:Number = NaN;
         var _loc19_:Number = NaN;
         var _loc14_:Number = NaN;
         var _loc20_:Number = NaN;
         var _loc21_:int = 0;
         var _loc7_:MovieClip = null;
         var _loc10_:MovieClip = null;
         var _loc9_:GreestRecord = Reests.greest.items[param1];
         var _loc3_:MovieClip = new _loc9_.c();
         _loc4_ = 0;
         while(_loc4_ < _loc3_.numChildren)
         {
            _loc8_ = _loc3_.getChildAt(_loc4_) as MovieClip;
            if(_loc8_)
            {
               _loc8_.gotoAndStop(1 + Random.g() % _loc8_.totalFrames);
            }
            _loc4_++;
         }
         var _loc2_:BitmapData = new BitmapData(_loc9_.rect.width,_loc9_.rect.height,true,0);
         _loc2_.draw(_loc3_);
         var _loc16_:int = 0;
         var _loc15_:int = _loc2_.width / 2;
         while(_loc16_ < _loc2_.height && _loc2_.getPixel32(_loc15_,_loc16_) == 0)
         {
            _loc16_++;
         }
         var _loc13_:Number = _loc16_ + 1;
         _loc16_ = _loc2_.width - 1;
         while(_loc16_ >= 0 && _loc2_.getPixel32(_loc15_,_loc16_) == 0)
         {
            _loc16_--;
         }
         var _loc6_:Number = _loc16_ - 1;
         var _loc11_:Number = _loc6_ - _loc13_;
         var _loc18_:int = 8;
         while(_loc18_ > 0)
         {
            _loc12_ = Random.g() % 50;
            _loc12_ *= _loc12_;
            _loc12_ = 1 + _loc12_ / 833;
            _loc5_ = 0.8 + Random.rnd() * 0.6;
            _loc17_ = Random.rnd() * 20 + 5;
            _loc19_ = -9 + Random.rnd() * 4;
            _loc14_ = _loc13_ + Random.rnd() * _loc11_;
            _loc20_ = 3 + Random.rnd() * 6;
            _loc21_ = Random.g();
            while(_loc12_ > 0)
            {
               _loc7_ = new detailsSClass();
               _loc10_ = new detailsSClass();
               _loc7_.gotoAndStop(_loc21_ % _loc7_.totalFrames + 1);
               _loc10_.gotoAndStop(_loc21_ % _loc10_.totalFrames + 1);
               _loc10_.scaleX = _loc5_;
               _loc10_.scaleY = -_loc5_;
               _loc7_.scaleX = _loc5_;
               _loc7_.scaleY = _loc5_;
               _loc10_.x = 0;
               _loc10_.y = _loc14_;
               _loc10_.x = _loc9_.rect.width - 1;
               _loc7_.y = _loc14_;
               _loc7_.rotation = _loc17_ - 90;
               _loc10_.rotation = -_loc17_ - 90;
               while(_loc2_.getPixel32(_loc7_.x,_loc7_.y) == 0)
               {
                  _loc7_.x += 1;
               }
               while(_loc2_.getPixel32(_loc10_.x,_loc10_.y) == 0)
               {
                  _loc10_.x -= 1;
               }
               if(_loc7_.x < _loc9_.rect.width / 2)
               {
                  _loc3_.addChild(_loc7_);
               }
               if(_loc10_.x > _loc9_.rect.width / 2)
               {
                  _loc3_.addChild(_loc10_);
               }
               _loc5_ *= 0.9;
               _loc17_ += _loc19_;
               _loc14_ += _loc20_ * _loc5_;
               if(_loc14_ > _loc6_)
               {
                  break;
               }
               _loc12_--;
            }
            _loc18_--;
         }
         _loc2_.dispose();
         Galaxy.aplyColorsToTexture(param1,titleColors,1,0,-1,_loc3_);
      }
   }
}

