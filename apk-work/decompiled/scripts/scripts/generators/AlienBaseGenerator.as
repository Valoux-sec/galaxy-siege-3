package generators
{
   import engine.Lib;
   import engine.MDisplayObject;
   import engine.MSprite;
   import gameObjects.AlienBaseItem;
   import gameObjects.AlienHeart;
   import gameObjects.StaticUnit;
   import gameObjects.scenes.GameplayScene;
   
   public class AlienBaseGenerator
   {
      
      private static var attackX:Number;
      
      private static var attackY:Number;
      
      private static var level:Number;
      
      private static var X:Number;
      
      private static var Y:Number;
      
      private static var latestLayerY:int;
      
      private static var latestLayerX:int;
      
      private static var bgpos:int;
      
      private static var curY:int;
      
      private static var curX:int;
      
      private static var baseW:int;
      
      private static var heart:AlienHeart;
      
      private static var lX:Number;
      
      private static var lY:Number;
      
      private static var lA:Number;
      
      private static var rX:Number;
      
      private static var rY:Number;
      
      private static var rA:Number;
      
      private static var eyeLX:Number;
      
      private static var eyeLY:Number;
      
      private static var eyeRX:Number;
      
      private static var eyeRY:Number;
      
      private static var damage:int;
      
      private static var angle:Number;
      
      public function AlienBaseGenerator()
      {
         super();
      }
      
      private static function generateBaseHere(param1:Number, param2:Number) : Boolean
      {
         var _loc10_:int = 0;
         var _loc4_:int = 0;
         var _loc5_:Array = null;
         var _loc11_:int = 0;
         var _loc9_:String = null;
         var _loc7_:MDisplayObject = null;
         var _loc3_:Number = NaN;
         var _loc6_:Number = NaN;
         var _loc8_:String = null;
         var _loc12_:MDisplayObject = null;
         if(param2 < 75 || GameplayScene.isGround(param1 - 75,param2) || GameplayScene.isGround(param1 + 75,param2) || GameplayScene.isGround(param1,param2))
         {
            AlienBaseItem.clearList();
            eyeLX = NaN;
            X = param1;
            Y = param2;
            lX = param1;
            lY = param2;
            rX = param1;
            rY = param2;
            bgpos = 1;
            Random.seed(Galaxy.SEED);
            angle = 3.141592653589793 / 2;
            lA = angle;
            rA = angle;
            latestLayerY = 0;
            heart = null;
            heart = addLairObj("lair_h",0,0) as AlienHeart;
            heart.posX = 0;
            heart.posY = -200;
            _loc10_ = -1;
            _loc10_ = _loc10_ + Math.min(level / 2,5);
            _loc10_ = _loc10_ + Math.min(level / 8,5);
            _loc10_ = _loc10_ + Math.min(level / 16,5);
            _loc10_ = _loc10_ + Math.min(level / 32,5);
            _loc4_ = 0;
            curX = 1;
            curY = 0;
            latestLayerX = 0;
            latestLayerY = 0;
            damage = 1 + level / 10;
            _loc5_ = [];
            while(_loc10_ > 0)
            {
               _loc11_ = Random.g() & 0xFF;
               if(_loc11_ < 50)
               {
                  _loc5_.push("lair_e");
               }
               else if(_loc11_ < 170)
               {
                  _loc5_.push("lair_s");
               }
               else
               {
                  _loc4_++;
               }
               _loc10_--;
            }
            if(level > 1)
            {
               _loc5_.splice(Random.g() % (_loc5_.length + 1),0,"lair_s");
            }
            while(_loc5_.length > 0)
            {
               addNextObj(_loc5_.pop());
            }
            while(_loc4_ > 0)
            {
               addNextObj("lair_b");
               _loc4_--;
            }
            addSides();
            heart.parent.addChild(heart);
            GameplayScene.pointToThisTarget(heart);
            switch(level % Math.min(6,3 + int(level / 3)))
            {
               case 5:
                  _loc9_ = "lair_i_p5";
                  break;
               case 4:
                  _loc9_ = "lair_i_p4";
                  break;
               case 3:
                  _loc9_ = "lair_i_p3";
                  break;
               case 2:
                  _loc9_ = "lair_i_p";
                  break;
               case 1:
                  _loc9_ = "lair_i_t";
                  break;
               case 0:
                  _loc9_ = "lair_i_p2";
            }
            _loc12_ = Lib.loadObject(_loc9_);
            _loc12_.x = heart.x;
            _loc7_ = heart.baseUnits[heart.baseUnits.length - 1];
            if(_loc7_)
            {
               _loc12_.y = _loc7_.y;
            }
            else
            {
               _loc12_.y = heart.y;
            }
            _loc12_.y += 45;
            GameplayScene.mainLayer.addChildAfter(_loc12_,heart);
            _loc3_ = _loc12_.x;
            _loc6_ = _loc12_.y - 20;
            _loc8_ = "";
            switch((level + GameplayScene.currentLevelY * 2) % Math.min(5,2 + int(level / 3)))
            {
               case 1:
                  _loc8_ = "2";
                  break;
               case 2:
                  _loc8_ = "3";
                  break;
               case 3:
                  _loc8_ = "4";
                  break;
               case 4:
                  _loc8_ = "5";
            }
            _loc12_ = Lib.loadObject("lair_i_el" + _loc8_);
            _loc12_.x = _loc3_ - 30;
            _loc12_.y = _loc6_;
            GameplayScene.mainLayer.addChild(_loc12_);
            _loc12_ = Lib.loadObject("lair_i_er" + _loc8_);
            _loc12_.x = _loc3_ + 30;
            _loc12_.y = _loc6_;
            GameplayScene.mainLayer.addChild(_loc12_);
            AlienBaseItem.frame2forAll();
            AlienBaseItem.stopAll();
            return true;
         }
         return false;
      }
      
      private static function addNextObj(param1:String) : void
      {
         addLairObjSymmetry(param1,curX,curY);
         curX = curX + 1;
         if(curX > 2 + Random.g() % Math.min(6,2 + int(level / 8)))
         {
            curX = 0;
            curY = curY + 1;
         }
      }
      
      private static function addLairObjSymmetry(param1:String, param2:int, param3:int) : void
      {
         addLairObj(param1,param2,param3);
         if(param2 != 0)
         {
            addLairObj(param1,-param2,param3);
         }
         if(latestLayerY != param3)
         {
            addSides();
            latestLayerY = param3;
         }
         latestLayerX = param2;
      }
      
      private static function findGroundANdAddObj(param1:String, param2:Number, param3:Number, param4:Number, param5:Number) : void
      {
         var _loc8_:Number = NaN;
         var _loc9_:Number = NaN;
         var _loc6_:StaticUnit = null;
         var _loc7_:int = 40;
         while(_loc7_ > 0)
         {
            _loc8_ = param2 + Math.cos(param4) * 70;
            _loc9_ = param3 + Math.sin(param4) * 70;
            if(GameplayScene.isGround(_loc8_,_loc9_))
            {
               _loc6_ = addLairObj(param1,_loc8_,_loc9_);
               if(param5 < 0)
               {
                  rX = _loc8_;
                  rY = _loc9_;
                  rA = param4 + 3.141592653589793 / 2;
               }
               else
               {
                  lX = _loc8_;
                  lY = _loc9_;
                  lA = param4 - 3.141592653589793 / 2;
               }
               break;
            }
            param4 += param5;
            _loc7_--;
         }
      }
      
      private static function addSides() : void
      {
         var _loc2_:MSprite = Lib.loadObject("lair_") as MSprite;
         _loc2_.x = latestLayerX * -60 - 45 + X;
         _loc2_.y = latestLayerY * 55 + Y;
         _loc2_.r = 0;
         GameplayScene.mainLayer.addChildAt(_loc2_,bgpos++);
         var _loc1_:MSprite = Lib.loadObject("lair_") as MSprite;
         _loc1_.x = latestLayerX * 60 + 45 + X;
         _loc1_.y = latestLayerY * 55 + Y;
         _loc1_.scaleX = -1;
         _loc1_.r = 0;
         GameplayScene.mainLayer.addChildAt(_loc1_,bgpos++);
         if(isNaN(eyeLX) || Random.rnd() > 0.5)
         {
            eyeLX = _loc2_.x;
            eyeLY = _loc2_.y;
            eyeRX = _loc1_.x;
            eyeRY = _loc1_.y;
         }
      }
      
      private static function addLairObj(param1:String, param2:int, param3:int) : StaticUnit
      {
         param2 *= 60;
         param2 += X;
         param3 *= 55;
         param3 += Y;
         var _loc5_:StaticUnit = Lib.loadObject(param1) as StaticUnit;
         _loc5_.x = param2;
         _loc5_.y = param3;
         _loc5_.r = 3.141592653589793 / 2;
         _loc5_.damage = damage;
         GameplayScene.mainLayer.addChild(_loc5_);
         var _loc4_:MSprite = Lib.loadObject("lair_c") as MSprite;
         _loc4_.x = param2;
         _loc4_.y = param3;
         _loc4_.r = 0;
         GameplayScene.mainLayer.addChildAt(_loc4_,bgpos++);
         _loc5_.HP += level * _loc5_.currentHP;
         if(heart)
         {
            heart.baseUnits.push(_loc5_);
         }
         return _loc5_;
      }
      
      public static function generate(param1:int, param2:Number, param3:Number) : void
      {
         level = param1;
         while(param3 > -100)
         {
            if(generateBaseHere(param2,param3))
            {
               return;
            }
            param3 -= 50;
         }
      }
   }
}

