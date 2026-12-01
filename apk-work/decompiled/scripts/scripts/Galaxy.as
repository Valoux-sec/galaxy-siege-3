package
{
   import engine.*;
   import engine.reest.*;
   import engine.system.*;
   import flash.display.*;
   import flash.filters.*;
   import flash.geom.Point;
   import flash.utils.*;
   import gameObjects.*;
   import gameObjects.scenes.*;
   import generators.*;
   
   public class Galaxy
   {
      
      private static const CONTAINERS_Q:Number = 0.72;
      
      private static const ENGINERS_Q:Number = 0.33;
      
      private static const PILOTS_Q:Number = 0.7;
      
      public static var mapGenerator:MapGenerator;
      
      public static var SEED:int = -1;
      
      public static var enginersCount:int;
      
      public static var pilotsCount:int;
      
      public static var bigPresent:Boolean;
      
      public static var midPresent:Boolean;
      
      public static var smallPresent:Boolean;
      
      public static var galaxySize:Number;
      
      public static var galaxyPower:Number;
      
      public static var aliensColor:ColorMatrixFilter;
      
      public static var friendsColor:ColorMatrixFilter;
      
      private static var map:Vector.<Vector.<Boolean>>;
      
      public static var W:int;
      
      public static var H:int;
      
      public static var rewardCrystals:int;
      
      public static var bulletType:int;
      
      private static var bigHandsNames:Array;
      
      public static var ironCount:int;
      
      private static var currentTextures:int = -1;
      
      private static var currentIsGrayscqle:Boolean;
      
      private static var currentFriendsIsGrayscqle:Boolean = true;
      
      private static var _Lair_past:Class;
      
      private static var lairEyeClass:Class;
      
      private static var zubClass:Class;
      
      private static var necksClass:Class;
      
      private static var handClass:Class;
      
      private static var spikesClass:Class;
      
      private static var eyesClass:Class;
      
      private static var jawsClass:Class;
      
      private static var attackPoint:Number;
      
      private static var handFrame:int;
      
      public static var isGrayScale:Boolean = false;
      
      public static var name:String;
      
      private static var starts:Array;
      
      private static var allletters:Array;
      
      private static var mids:Array;
      
      private static var ends:Array;
      
      private static var glasn:Array;
      
      private static var soglasn:Array;
      
      public static var nameSeedShift:int = 444;
      
      private static var gens:Array = new Array(new MapGenerator());
      
      private static var tilesets:Array = new Array(26,31,35,43);
      
      private static var legsr:Array = [];
      
      private static var legsl:Array = [];
      
      private static var faceParts:Array = [];
      
      private static var shadowFilter:ColorMatrixFilter = new ColorMatrixFilter(new Array(0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0.5,0));
      
      private static var borderFlt:Array = new Array(null,new GlowFilter(6553600,1,1.99,1.99,11,1),new GlowFilter(6553600,1,1,1.1,11,1));
      
      public function Galaxy()
      {
         super();
      }
      
      public static function resetAssets() : void
      {
         currentFriendsIsGrayscqle = true;
         Hangar.needInit = true;
         Background.currentTextures = -1;
         currentTextures = -1;
         starts = null;
         init();
         Player.init();
      }
      
      public static function getClassByName(param1:String) : Class
      {
         return getDefinitionByName(param1) as Class;
      }
      
      public static function init() : void
      {
         handClass = getClassByName("_enemy_hand");
         _Lair_past = getClassByName("_Lair_past");
         lairEyeClass = getClassByName("_Lair_eye");
         zubClass = getClassByName("_pic_zub");
         necksClass = getClassByName("_enemy_neck");
         spikesClass = getClassByName("_enemy_spike");
         eyesClass = getClassByName("_enemy_eye");
         jawsClass = getClassByName("_enemy_jaws");
         starts = MLocale.g("GALAXY_S").split(",");
         mids = MLocale.g("GALAXY_M").split(",");
         ends = MLocale.g("GALAXY_E").split(",");
         glasn = MLocale.g("GALAXY_GL").split(",");
         soglasn = MLocale.g("GALAXY_SO").split(",");
         bigHandsNames = Lib.getObjectsList("enemyHand_");
         allletters = glasn.concat(soglasn);
      }
      
      public static function generate(param1:int, param2:int, param3:Boolean = false) : void
      {
         var _loc8_:int = 0;
         var _loc10_:String = null;
         var _loc4_:Array = null;
         var _loc12_:int = 0;
         var _loc14_:int = 0;
         var _loc7_:int = 0;
         var _loc9_:Boolean = false;
         var _loc16_:AlienSpy = null;
         SEED = GameplayScene.xyToSeed(param1,param2);
         var _loc6_:int = GameplayScene.xyToLevelNum(param1,param2);
         mapGenerator = gens[SEED % gens.length];
         genarateAward(SEED,_loc6_);
         Random.seed(SEED);
         var _loc17_:int = 1 + Math.min(_loc6_ / 10,3);
         bigPresent = true;
         smallPresent = true;
         midPresent = true;
         if(_loc6_ >= 4)
         {
            _loc8_ = Random.g() & 7;
            _loc8_ *= _loc8_;
            _loc8_ = _loc8_ / 18;
            while(_loc8_ > 0)
            {
               _loc7_ = Random.g() & 0x7F;
               if(_loc7_ < 42)
               {
                  smallPresent = false;
               }
               else if(_loc7_ < 84)
               {
                  midPresent = false;
               }
               else
               {
                  bigPresent = false;
               }
               _loc8_--;
            }
         }
         else if(_loc6_ >= 2)
         {
            bigPresent = false;
         }
         else
         {
            bigPresent = false;
            midPresent = false;
         }
         Alien.settingsSmall.init(1,_loc6_,_loc17_);
         if(midPresent)
         {
            Alien.settingsMiddle.init(8,_loc6_,_loc17_);
         }
         if(bigPresent)
         {
            Alien.settingsBig.init(64,_loc6_,_loc17_);
         }
         bulletType = (Random.g() & 0x0F) + 2;
         Alien.globalTargetSpeed1 = 0.008 + Random.rnd() * 0.004;
         Alien.globalTargetSpeed2 = 0.00203 + Random.rnd() * 0.002;
         if((Random.g() & 1) == 0)
         {
            Alien.globalTargetSpeed1 *= -1;
         }
         isGrayScale = param3;
         recreateTextures(SEED);
         isGrayScale = false;
         if(_loc6_ == 0)
         {
            Alien.resSapwnQuantity = 6;
         }
         else if(_loc6_ < 4)
         {
            Alien.resSapwnQuantity = 16;
         }
         else
         {
            Alien.resSapwnQuantity = 90;
         }
         generateName(SEED);
         enginersCount = 0;
         pilotsCount = 0;
         if(!GameplayScene.resourcesIsSaved(param1,param2))
         {
            if(_loc6_ > 1)
            {
               enginersCount = Random.rnd() + 0.33;
               enginersCount = Math.min(enginersCount,40 - Hangar.enginersCount);
               pilotsCount = Random.rnd() + 0.7;
               pilotsCount = Math.min(pilotsCount,45 - Hangar.portSize);
            }
         }
         else
         {
            _loc10_ = Settings.read(GameplayScene.settingsPrefix(param1,param2) + "_rs");
            if(_loc10_ && _loc10_ != "empty")
            {
               _loc4_ = _loc10_.split("#");
               for each(_loc10_ in _loc4_)
               {
                  if(_loc10_.indexOf("res_aust") > 0)
                  {
                     pilotsCount = pilotsCount + 1;
                  }
                  else if(_loc10_.indexOf("res_enginer") > 0)
                  {
                     enginersCount = enginersCount + 1;
                  }
               }
            }
         }
         if(param3)
         {
            return;
         }
         mapGenerator.generateSize(_loc6_);
         map = GameplayScene.map;
         var _loc11_:MTileGrid = GameplayScene.mapGrid;
         _loc12_ = 0;
         while(_loc12_ < _loc11_.W)
         {
            _loc14_ = 0;
            while(_loc14_ < _loc11_.H)
            {
               _loc11_.setTile(_loc12_,_loc14_,-1);
               _loc14_++;
            }
            _loc12_++;
         }
         GameplayScene.W = W;
         GameplayScene.H = H;
         _loc11_.W = W;
         _loc11_.H = H;
         _loc11_.renewAllMap();
         var _loc5_:int = _loc6_;
         galaxyPower = 26 + _loc6_ * 20;
         if(Math.random() % _loc6_ > 40)
         {
            galaxyPower /= 2;
            Alien.settingsSmall.multiply(2);
            Alien.settingsMiddle.multiply(2);
            Alien.settingsBig.multiply(2);
         }
         if(!map || map.length != W || map[0].length != H)
         {
            map = new Vector.<Vector.<Boolean>>(W,true);
            _loc7_ = 0;
            while(_loc7_ < W)
            {
               map[_loc7_] = new Vector.<Boolean>(H,true);
               _loc7_++;
            }
         }
         GameplayScene.map = map;
         mapGenerator.generateMap(map,SEED);
         var _loc13_:int = GameplayScene.shipStartX / 50;
         var _loc15_:int = GameplayScene.shipStartY / 50;
         _loc12_ = _loc13_ - 3;
         while(_loc12_ <= _loc13_ + 3)
         {
            _loc14_ = _loc15_ - 3;
            while(_loc14_ <= _loc15_ + 3)
            {
               if(_loc12_ >= 0 && _loc12_ < W)
               {
                  if(_loc14_ >= 0 && _loc14_ < H)
                  {
                     map[_loc12_][_loc14_] = false;
                  }
               }
               _loc14_++;
            }
            _loc12_++;
         }
         refreshMapTileView();
         _loc7_ = Math.min(2,Random.g() % _loc6_ / 15);
         while(_loc7_ > 0)
         {
            _loc14_ = H / 5 + Random.g() % (H * 0.6);
            _loc12_ = W / 2;
            _loc9_ = (Random.g() & 1) != 0;
            if(_loc9_)
            {
               while(_loc12_ < W && !map[_loc12_][_loc14_])
               {
                  _loc12_++;
               }
            }
            else
            {
               while(_loc12_ >= 0 && !map[_loc12_][_loc14_])
               {
                  _loc12_--;
               }
               _loc12_++;
            }
            _loc16_ = Lib.loadObject("alien_spy") as AlienSpy;
            if(_loc9_)
            {
               _loc16_.r += 3.141592653589793;
            }
            _loc16_.x = _loc12_ * 50;
            _loc16_.y = _loc14_ * 50 + 25;
            GameplayScene.mainLayer.addChildAt(_loc16_,0);
            _loc7_--;
         }
         if(!GameplayScene.resourcesIsSaved(param1,param2))
         {
            generateResources(_loc6_);
         }
         generatePermanentResources(_loc6_);
      }
      
      private static function genarateAward(param1:int, param2:int) : void
      {
         rewardCrystals = 10 + Random.g() % 7 + param2 / 2 + param2 / 10;
      }
      
      private static function generatePermanentResources(param1:int) : void
      {
         var _loc2_:int = 0;
         Random.seed(Math.random() * 100000);
         _loc2_ = Math.min(4,param1 / 2);
         while(_loc2_ > 0)
         {
            mapGenerator.placeResource(GameplayScene.spawnResource(0,0,"res_f"));
            _loc2_--;
         }
      }
      
      private static function generateResources(param1:int) : void
      {
         var _loc2_:Resource = null;
         var _loc5_:int = 0;
         Random.seed(SEED + 77);
         if(param1 > 1 && Random.rnd() > 0.72)
         {
            mapGenerator.placeResource(GameplayScene.spawnResource(0,0,"res_cont"));
         }
         var _loc3_:Number = Random.rnd();
         var _loc4_:int = _loc3_ * _loc3_ * 15;
         _loc4_ = _loc4_ + (5 + param1);
         while(_loc4_ > 0)
         {
            _loc2_ = GameplayScene.spawnResource(0,0);
            mapGenerator.placeResource(_loc2_);
            _loc4_--;
         }
         if(param1 > 3)
         {
            _loc4_ = Random.g() % 2;
            while(_loc4_ > 0)
            {
               _loc2_ = GameplayScene.spawnResource(0,0,"res_G");
               mapGenerator.placeResource(_loc2_);
               _loc4_--;
            }
            _loc4_ = Random.g() % 2;
            while(_loc4_ > 0)
            {
               _loc2_ = GameplayScene.spawnResource(0,0,"res_R");
               mapGenerator.placeResource(_loc2_);
               _loc4_--;
            }
            _loc4_ = Random.g() % 2;
            while(_loc4_ > 0)
            {
               _loc2_ = GameplayScene.spawnResource(0,0,"res_B");
               mapGenerator.placeResource(_loc2_);
               _loc4_--;
            }
         }
         _loc5_ = 0;
         while(_loc5_ < enginersCount)
         {
            _loc2_ = GameplayScene.spawnResource(0,0,"res_enginer");
            mapGenerator.placeResource(_loc2_);
            _loc5_++;
         }
         _loc5_ = 0;
         while(_loc5_ < pilotsCount)
         {
            _loc2_ = GameplayScene.spawnResource(0,0,"res_aust");
            mapGenerator.placeResource(_loc2_);
            _loc5_++;
         }
      }
      
      private static function cellType(param1:int, param2:int) : Boolean
      {
         if(param1 < 0)
         {
            return false;
         }
         if(param2 < 0)
         {
            return false;
         }
         if(param1 >= W)
         {
            return false;
         }
         if(param2 >= H)
         {
            return false;
         }
         return map[param1][param2];
      }
      
      private static function recreateTextures(param1:int) : void
      {
         var _loc12_:ColorMatrixFilter = null;
         var _loc15_:int = 0;
         var _loc8_:Array = null;
         var _loc11_:ColorMatrixFilter = null;
         var _loc2_:MovieClip = null;
         var _loc10_:int = 0;
         var _loc3_:MovieClip = null;
         var _loc7_:MDisplayObjectContainer = null;
         var _loc6_:String = null;
         var _loc13_:int = 0;
         var _loc14_:Number = NaN;
         var _loc9_:Number = NaN;
         var _loc4_:Number = NaN;
         var _loc5_:AlienPart = null;
         param1 += 1332;
         if(currentTextures != param1 || isGrayScale != currentIsGrayscqle)
         {
            currentTextures = param1;
            currentIsGrayscqle = isGrayScale;
            Random.seed(param1);
            _loc12_ = new ColorMatrixFilter(new Array(rnd() * 0.3 + 0.2,rnd(),1,0,0,rnd() * 0.3 + 0.1,rnd(),1,0,0,rnd() * 0.3 + 0,rnd(),1,0,0,0,0,0,1,0));
            _loc15_ = Random.g() / 117 % tilesets.length;
            aplyColorsToTexture(80,_loc12_);
            aplyColorsToTexture(26,_loc12_,0,0,tilesets[_loc15_]);
            _loc8_ = _loc12_.matrix.concat();
            _loc8_[2] = Background.spaceR;
            _loc8_[7] = Background.spaceG;
            _loc8_[12] = Background.spaceB;
            _loc11_ = new ColorMatrixFilter(_loc8_);
            _loc2_ = new (getClassByName("_bg_grounds") as Class)();
            handFrame = _loc15_;
            aplyColorsToTexture(120,_loc11_,0,0,-1,_loc2_);
            aliensColor = new ColorMatrixFilter(new Array(rnd() * 0.7,rnd() * 0.7 + 0.2,1,0,0,rnd() * 0.7,rnd() * 0.7 + 0.2,1,0,0,rnd() * 0.7,rnd() * 0.7 + 0.2,1,0,0,0,0,0,1,0));
            aplyColorsToTexture(117,aliensColor);
            aplyColorsToTexture(118,aliensColor);
            handFrame = 0;
            aplyColorsToTexture(121,aliensColor,0,0);
            handFrame = 1;
            aplyColorsToTexture(121,aliensColor,0,1);
            aplyColorsToTexture(122,aliensColor);
            aplyColorsToTexture(123,aliensColor);
            aplyColorsToTexture(126,aliensColor);
            aplyColorsToTexture(127,aliensColor);
            aplyColorsToTexture(184,aliensColor);
            aplyColorsToTexture(186,aliensColor);
            aplyColorsToTexture(187,aliensColor);
            aplyColorsToTexture(188,aliensColor);
            handFrame = 0;
            aplyColorsToTexture(183,aliensColor,0,0);
            handFrame = 1;
            aplyColorsToTexture(183,aliensColor,0,1);
            handFrame = Random.g();
            _loc3_ = new necksClass();
            aplyColorsToTexture(42,aliensColor,2,0,-1,_loc3_);
            _loc10_ = Random.g();
            generateAlienBody(_loc10_,33,aliensColor,2);
            Alien.settingsSmall.attackPoint = attackPoint;
            if(midPresent)
            {
               generateAlienBody(_loc10_,36,aliensColor,3);
               Alien.settingsMiddle.attackPoint = attackPoint;
            }
            if(bigPresent)
            {
               generateAlienBody(_loc10_,38,aliensColor,4);
               Alien.settingsBig.attackPoint = attackPoint;
               _loc3_ = new handClass();
               handFrame = Random.g();
               aplyColorsToTexture(40,aliensColor,2,0,-1,_loc3_);
               svichChildrensToFrame2(_loc3_);
               aplyColorsToTexture(40,aliensColor,2,1,-1,_loc3_);
               _loc7_ = Lib.loadObject("enemyBody");
               _loc6_ = rndElement(bigHandsNames);
               _loc13_ = Random.g() % 30;
               _loc13_ = 1.4 + _loc13_ * _loc13_ / 290;
               _loc14_ = 0.7 + rnd() * 0.3;
               _loc9_ = -2.741592653589793 + rnd() * 1.9;
               _loc4_ = -_loc9_ * (0.3 + rnd() * 0.5) / _loc13_;
               AlienPart.phaseShift = 4 * rnd() + 1;
               AlienPart.seed = SEED;
               while(_loc13_ > 0)
               {
                  _loc5_ = Lib.loadObject(_loc6_) as AlienPart;
                  _loc5_.x = Math.cos(_loc9_) * 20;
                  _loc5_.y = Math.sin(_loc9_) * 20;
                  _loc5_.r = _loc9_;
                  _loc5_.scale = _loc14_;
                  _loc5_.constructor();
                  _loc7_.addChildAt(_loc5_,0);
                  _loc5_ = Lib.loadObject(_loc6_) as AlienPart;
                  _loc5_.x = Math.cos(_loc9_) * 20;
                  _loc5_.y = Math.sin(_loc9_) * 20;
                  _loc5_.r = _loc9_;
                  _loc5_.scale = _loc14_;
                  _loc5_.constructor();
                  _loc5_.reflect();
                  _loc7_.addChildAt(_loc5_,0);
                  _loc14_ *= 0.79;
                  _loc9_ += _loc4_;
                  _loc13_--;
               }
               _loc7_.x = 0;
               _loc7_.y = 0;
               Lib.saveObject(_loc7_,"alien_B");
            }
            _loc3_ = new lairEyeClass();
            handFrame = Random.g() % (_loc3_.totalFrames / 2) * 2;
            aplyColorsToTexture(176,aliensColor,0,0,-1,_loc3_);
            handFrame = handFrame + 1;
            aplyColorsToTexture(176,aliensColor,0,1,-1,_loc3_);
            _loc3_ = new _Lair_past();
            handFrame = Random.g() % _loc3_.totalFrames;
            aplyColorsToTexture(177,aliensColor,0,0,-1,_loc3_);
            handFrame = Random.g();
            _loc3_ = new zubClass();
            aplyColorsToTexture(180,aliensColor,0,0,-1,_loc3_);
            recreateFriendsColors();
         }
      }
      
      private static function generateAlienBody(param1:int, param2:int, param3:ColorMatrixFilter, param4:Number) : void
      {
         var _loc6_:int = 0;
         var _loc5_:MovieClip = generateAlien(param2,param4,param1);
         aplyColorsToTexture(param2,param3,2,0,-1,_loc5_,true);
         _loc6_ = 0;
         while(_loc6_ < legsl.length)
         {
            moveAlienPart(legsl[_loc6_],legsr[_loc6_]);
            _loc6_++;
         }
         _loc6_ = 0;
         while(_loc6_ < faceParts.length)
         {
            svichChildrensToFrame2(faceParts[_loc6_]);
            _loc6_++;
         }
         aplyColorsToTexture(param2,param3,2,1,-1,_loc5_);
      }
      
      private static function moveAlienPart(param1:MovieClip, param2:MovieClip) : void
      {
         var _loc3_:Number = rnd() * 60 - 30;
         if(!param1.currentLabel || param1.currentLabel.charAt(0) != "f")
         {
            param1.rotation += _loc3_;
            param2.rotation -= _loc3_;
         }
         svichChildrensToFrame2(param1);
         svichChildrensToFrame2(param2);
      }
      
      private static function svichChildrensToFrame2(param1:MovieClip) : void
      {
         var _loc2_:int = 0;
         var _loc3_:MovieClip = null;
         _loc2_ = 0;
         while(_loc2_ < param1.numChildren)
         {
            _loc3_ = param1.getChildAt(_loc2_) as MovieClip;
            if(_loc3_)
            {
               if(_loc3_.totalFrames > 1)
               {
                  _loc3_.gotoAndStop(2);
               }
            }
            _loc2_++;
         }
      }
      
      private static function generateAlien(param1:int, param2:Number, param3:Number) : MovieClip
      {
         var _loc9_:int = 0;
         var _loc12_:MovieClip = null;
         var _loc16_:int = 0;
         var _loc10_:Number = NaN;
         var _loc18_:Number = NaN;
         var _loc19_:Number = NaN;
         var _loc20_:int = 0;
         var _loc11_:MovieClip = null;
         var _loc14_:MovieClip = null;
         var _loc7_:Number = NaN;
         var _loc8_:Number = NaN;
         var _loc4_:MovieClip = null;
         var _loc13_:GreestRecord = Reests.greest.items[param1];
         var _loc6_:MovieClip = new _loc13_.c();
         _loc9_ = 0;
         while(_loc9_ < _loc6_.numChildren)
         {
            _loc12_ = _loc6_.getChildAt(_loc9_) as MovieClip;
            if(_loc12_)
            {
               _loc12_.gotoAndStop(1 + Random.g() % _loc12_.totalFrames);
            }
            _loc9_++;
         }
         var _loc15_:int = param2 * 2;
         var _loc17_:Number = (param2 - 2) * 1 + 1;
         if((Random.g() & 0x7F) < 60)
         {
            _loc15_--;
         }
         legsl.length = 0;
         legsr.length = 0;
         faceParts.length = 0;
         var _loc5_:BitmapData = new BitmapData(_loc13_.rect.width,_loc13_.rect.height,true,0);
         _loc5_.draw(_loc6_);
         while(_loc15_ > 0)
         {
            _loc16_ = Random.g() % 50;
            _loc16_ *= _loc16_;
            _loc16_ = 1 + _loc16_ / 833;
            _loc10_ = 0.7 + rnd() * 0.3 * _loc17_;
            _loc18_ = (rnd() * 0.8 + 0.2) * 3.141592653589793;
            _loc19_ = 0.2 + rnd() * 0.4;
            _loc20_ = Random.g();
            while(_loc16_ > 0)
            {
               _loc11_ = new spikesClass();
               _loc14_ = new spikesClass();
               _loc11_.gotoAndStop(_loc20_ % _loc11_.totalFrames + 1);
               _loc14_.gotoAndStop(_loc20_ % _loc14_.totalFrames + 1);
               _loc14_.scaleX = _loc10_;
               _loc14_.scaleY = _loc10_;
               _loc11_.scaleX = _loc10_;
               _loc11_.scaleY = -_loc10_;
               _loc14_.x = _loc13_.rect.width / 2;
               _loc14_.y = _loc14_.x;
               _loc11_.x = _loc14_.x;
               _loc11_.y = _loc14_.x;
               _loc11_.rotation = _loc18_ * 57.29577;
               _loc14_.rotation = -_loc11_.rotation;
               _loc7_ = Math.cos(_loc18_);
               _loc8_ = -Math.sin(_loc18_);
               while(_loc5_.getPixel32(_loc11_.x,_loc11_.y) > 0)
               {
                  _loc14_.x += _loc7_;
                  _loc14_.y += _loc8_;
                  _loc11_.x += _loc7_;
                  _loc11_.y -= _loc8_;
               }
               legsl.push(_loc11_);
               legsr.push(_loc14_);
               _loc6_.addChild(_loc11_);
               _loc6_.addChild(_loc14_);
               _loc10_ *= 0.9;
               _loc18_ += _loc19_;
               _loc16_--;
            }
            _loc15_--;
         }
         _loc11_ = new eyesClass();
         _loc14_ = new eyesClass();
         _loc11_.gotoAndStop(param3 % _loc11_.totalFrames + 1);
         _loc14_.gotoAndStop(param3 % _loc14_.totalFrames + 1);
         _loc10_ = 0.8 + rnd() * 0.2;
         _loc18_ = -0.2 + rnd() * 0.4;
         _loc14_.scaleX = _loc10_;
         _loc14_.scaleY = -_loc10_;
         _loc11_.scaleX = _loc10_;
         _loc11_.scaleY = _loc10_;
         _loc14_.x = 0;
         _loc14_.y = 0;
         while(_loc5_.getPixel32(_loc14_.x + 1,_loc14_.y) == 0)
         {
            _loc14_.x = _loc13_.rect.width * (0.2 + rnd() * 0.6);
            _loc14_.y = _loc13_.rect.height * (rnd() * 0.47);
         }
         _loc11_.x = _loc14_.x;
         _loc11_.y = _loc13_.rect.height - _loc14_.y;
         _loc11_.rotation = _loc18_ * 57.29577;
         _loc14_.rotation = -_loc11_.rotation;
         if(param2 > 2 && (Random.g() & 1) != 0)
         {
            _loc4_ = new jawsClass();
            _loc4_.x = 0;
            _loc4_.y = _loc13_.rect.height / 2;
            _loc4_.gotoAndStop(Random.g() % _loc4_.totalFrames + 1);
            _loc9_ = 0;
            while(_loc9_ < 30 && _loc5_.getPixel32(_loc4_.x,_loc4_.y) == 0)
            {
               _loc4_.x = _loc11_.x + 5 + rnd() * 30;
               _loc9_++;
            }
            if(_loc9_ < 30)
            {
               _loc6_.addChild(_loc4_);
               faceParts.push(_loc4_);
            }
         }
         faceParts.push(_loc11_);
         faceParts.push(_loc14_);
         _loc6_.addChild(_loc11_);
         _loc6_.addChild(_loc14_);
         _loc5_.dispose();
         return _loc6_;
      }
      
      private static function rnd() : Number
      {
         return Random.g() % 200 / 199;
      }
      
      public static function aplyColorsToTexture(param1:int, param2:ColorMatrixFilter, param3:int = 0, param4:int = 0, param5:int = -1, param6:* = null, param7:Boolean = false, param8:int = -1, param9:int = -1, param10:Boolean = false) : void
      {
         var _loc11_:Number = NaN;
         var _loc14_:Number = NaN;
         var _loc15_:Number = NaN;
         var _loc19_:int = 0;
         var _loc18_:int = 0;
         var _loc17_:int = 0;
         if(isGrayScale)
         {
            _loc11_ = (param2.matrix[0] + param2.matrix[5] + param2.matrix[10]) / 3;
            _loc14_ = (param2.matrix[1] + param2.matrix[6] + param2.matrix[11]) / 3;
            _loc15_ = (param2.matrix[2] + param2.matrix[7] + param2.matrix[12]) / 3;
            param2 = new ColorMatrixFilter(new Array(_loc11_ * 0.5,_loc14_ * 0.5,_loc15_ * 0.5,0,0,_loc11_ * 2,_loc14_ * 2,_loc15_ * 2,0,0,_loc11_ * 0.5,_loc14_ * 0.5,_loc15_ * 0.5,0,0,0,0,0,1,0));
         }
         if(param5 < 0)
         {
            param5 = param1;
         }
         var _loc16_:GreestRecord = Reests.greest.items[param5];
         if(!param6)
         {
            param6 = new _loc16_.c();
         }
         if(param8 < 0)
         {
            param8 = _loc16_.rect.width;
         }
         if(param9 < 0)
         {
            param9 = _loc16_.rect.height;
         }
         var _loc12_:BitmapData = new BitmapData(param8 * TextureCreator.textureSizing,param9 * TextureCreator.textureSizing,true,0);
         if(param6 is MovieClip)
         {
            if(param6.totalFrames > 1)
            {
               param6.gotoAndStop(1 + handFrame % param6.totalFrames);
            }
            if(param10)
            {
               (param6 as MovieClip).x -= 4;
               (param6 as MovieClip).y -= 2;
               drawWithBorder(1,_loc12_,param6,param2);
               (param6 as MovieClip).y += 4;
               drawWithBorder(1,_loc12_,param6,param2);
               _loc12_.applyFilter(_loc12_,_loc12_.rect,new Point(),shadowFilter);
               (param6 as MovieClip).x += 4;
               (param6 as MovieClip).y -= 2;
            }
            drawWithBorder(param3,_loc12_,param6,param2);
         }
         else
         {
            _loc19_ = int((param6 as Array).length);
            for each(var _loc13_:MovieClip in param6)
            {
               if(--_loc19_ == 0)
               {
                  drawWithBorder(param3,_loc12_,_loc13_,param2);
               }
               else
               {
                  _loc13_.scaleX = _loc13_.scaleY = TextureCreator.textureSizing;
                  _loc12_.draw(_loc13_,_loc13_.transform.matrix);
               }
            }
         }
         if(param7)
         {
            _loc18_ = param9 / 2;
            _loc17_ = param8 / 2;
            while(_loc17_ < param8 && _loc12_.getPixel32(_loc17_,_loc18_) != 0)
            {
               _loc17_++;
            }
            attackPoint = _loc17_ - 4 - param8 / 2;
         }
         MT.overwriteTexture(param1,_loc12_,param4);
      }
      
      private static function drawWithBorder(param1:int, param2:BitmapData, param3:MovieClip, param4:ColorMatrixFilter) : void
      {
         param3.scaleX = param3.scaleY = TextureCreator.textureSizing;
         if(param1)
         {
            param3.filters = new Array(borderFlt[param1],param4);
         }
         else
         {
            param3.filters = new Array(param4);
         }
         param2.draw(param3,param3.transform.matrix);
      }
      
      public static function rndElement(param1:Array) : *
      {
         return param1[int(Random.g() / 117) % param1.length];
      }
      
      private static function attachToName(param1:String) : void
      {
         var _loc5_:String = name.charAt(name.length - 1);
         var _loc2_:String = param1.charAt(0);
         var _loc3_:Boolean = glasn.indexOf(_loc5_) >= 0;
         var _loc4_:Boolean = glasn.indexOf(_loc2_) >= 0;
         if(_loc5_ && _loc2_ && _loc3_ == _loc4_)
         {
            if(_loc3_)
            {
               name += rndElement(soglasn);
            }
            else
            {
               name += rndElement(glasn);
            }
         }
         name += param1;
      }
      
      public static function clearTile(param1:int, param2:int) : void
      {
         map[param1][param2] = false;
      }
      
      public static function refreshMapTileView() : void
      {
         var _loc1_:int = 0;
         var _loc2_:int = 0;
         var _loc3_:int = 0;
         _loc1_ = 0;
         while(_loc1_ < W)
         {
            _loc2_ = 0;
            while(_loc2_ < H)
            {
               _loc3_ = -1;
               if(cellType(_loc1_,_loc2_))
               {
                  _loc3_ = 0;
                  if(!cellType(_loc1_ + 1,_loc2_))
                  {
                     _loc3_ += 1;
                  }
                  if(!cellType(_loc1_,_loc2_ - 1))
                  {
                     _loc3_ += 2;
                  }
                  if(!cellType(_loc1_ - 1,_loc2_))
                  {
                     _loc3_ += 4;
                  }
                  if(!cellType(_loc1_,_loc2_ + 1))
                  {
                     _loc3_ += 8;
                  }
                  if(_loc3_ == 15)
                  {
                     map[_loc1_][_loc2_] = false;
                     _loc3_ = -1;
                  }
                  else if(_loc3_ == 0)
                  {
                     if(Random.g() & 1)
                     {
                        _loc3_ = 15;
                     }
                  }
               }
               GameplayScene.mapGrid.setTile(_loc1_,_loc2_,_loc3_);
               _loc2_++;
            }
            _loc1_++;
         }
         GameplayScene.mapGrid.renewAllMap();
      }
      
      public static function recreateTexturesAfterContextLose() : void
      {
         if(SEED > 0)
         {
            currentTextures = -1;
            recreateTextures(SEED);
         }
         recreateFriendsColors();
      }
      
      public static function recreateFriendsColors() : void
      {
         if(isGrayScale != currentFriendsIsGrayscqle)
         {
            currentFriendsIsGrayscqle = isGrayScale;
            ColorPicker.calculateColor0_6(Random.rnd() * 6);
            friendsColor = new ColorMatrixFilter(new Array(ColorPicker.R,rnd() * 0.2 + 0.8,1,0,0,ColorPicker.G,rnd() * 0.2 + 0.8,1,0,0,ColorPicker.B,rnd() * 0.2 + 0.8,1,0,0,0,0,0,1,0));
            aplyColorsToTexture(47,friendsColor);
            aplyColorsToTexture(48,friendsColor);
            aplyColorsToTexture(49,friendsColor);
            aplyColorsToTexture(133,friendsColor);
            aplyColorsToTexture(134,friendsColor);
         }
      }
      
      public static function generateName(param1:int, param2:Boolean = false) : void
      {
         var _loc4_:String = null;
         if(!param2)
         {
            Random.seed(param1 + nameSeedShift);
         }
         var _loc5_:Boolean = param2;
         if(!param2)
         {
            param2 = (Random.g() & 0x0F) <= 2;
         }
         name = "";
         if(!param2 || (Random.g() & 0x0F) > 3)
         {
            name += rndElement(starts);
         }
         var _loc3_:int = Random.g() % 100;
         if(param2)
         {
            _loc3_ = 0;
         }
         else if(_loc3_ < 15)
         {
            _loc3_ = 0;
         }
         else
         {
            _loc3_ = 1;
         }
         while(_loc3_ > 0)
         {
            attachToName(rndElement(allletters));
            _loc3_--;
         }
         if(!param2 || (Random.g() & 0x0F) > 3 || !name)
         {
            attachToName(rndElement(ends));
         }
         if(param2 && !_loc5_)
         {
            _loc4_ = name;
            generateName(param1,true);
            name += "-" + _loc4_;
         }
         if(!param2 && (Random.g() & 0x0F) < 2)
         {
            name += "-" + (int(1 + Random.g() % 9)).toString();
         }
      }
   }
}

