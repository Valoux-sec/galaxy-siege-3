package gameObjects
{
   import engine.Lib;
   import engine.MDisplayObject;
   import engine.MDisplayObjectContainer;
   import engine.MSprite;
   import engine.sound.Sounder;
   import engine.system.Keys;
   import engine.system.MLocale;
   import engine.system.Settings;
   import flash.geom.Point;
   import gameObjects.scenes.GameplayScene;
   
   public class Ship extends MDisplayObjectContainer
   {
      
      public static var SPEED:Number = 0.015;
      
      public static var IMPROVE_FIRERATE:int;
      
      public static var IMPROVE_SHIELD:int;
      
      private static var fuelIsGo:Boolean;
      
      private static var p:Point = new Point();
      
      public var guns:MDisplayObjectContainer;
      
      public var width:Number;
      
      public var height:Number;
      
      public var xSpeed:Number = 0;
      
      public var ySpeed:Number = 0;
      
      public var rSpeed:Number = 0;
      
      public var links:MDisplayObjectContainer;
      
      public var modules:MDisplayObjectContainer;
      
      private var onModuleLinks:Array = [];
      
      public var cabin:Module;
      
      private var engines:Array = [];
      
      public var TOTAL_FUEL:int;
      
      public var TOTAL_CABINS:int;
      
      public var TOTAL_CAPACITY:int;
      
      public var currentFuel:Number;
      
      private var fuelAlertShowed:Boolean;
      
      public function Ship()
      {
         super();
      }
      
      public function reclacStats(param1:Array = null) : void
      {
         if(!param1)
         {
            param1 = modules.childrens;
         }
         IMPROVE_FIRERATE = 0;
         IMPROVE_SHIELD = 0;
         SPEED = 0.015;
         TOTAL_FUEL = 0;
         TOTAL_CABINS = 0;
         TOTAL_CAPACITY = 0;
         for each(var _loc2_:Module in param1)
         {
            if(_loc2_.currentHP > 0)
            {
               if(_loc2_.type == 1)
               {
                  IMPROVE_FIRERATE = IMPROVE_FIRERATE + 1;
               }
               else if(_loc2_.type == 2)
               {
                  IMPROVE_SHIELD = IMPROVE_SHIELD + 1;
               }
               else if(_loc2_.type == 3)
               {
                  SPEED *= 1.3;
               }
               TOTAL_CAPACITY += _loc2_.capacity;
               TOTAL_FUEL += _loc2_.fuel;
               TOTAL_CABINS += _loc2_.controll;
            }
         }
      }
      
      public function rebuildLinks(param1:Array = null) : void
      {
         var _loc7_:Number = NaN;
         var _loc8_:Number = NaN;
         var _loc13_:int = 0;
         var _loc14_:int = 0;
         var _loc11_:Node = null;
         var _loc9_:int = 0;
         var _loc6_:int = 0;
         var _loc4_:MSprite = null;
         if(!param1)
         {
            param1 = modules.childrens;
            _loc7_ = 0;
            _loc8_ = 0;
         }
         else
         {
            _loc7_ = x_Global;
            _loc8_ = y_Global;
         }
         disposeLinks();
         Node.init(9,5);
         var _loc2_:Node = null;
         var _loc5_:Array = [];
         for each(var _loc10_:Module in param1)
         {
            _loc13_ = (_loc10_.toX - _loc7_ + 25) / 50;
            _loc14_ = (_loc10_.toY - _loc8_ + 25) / 50;
            _loc11_ = Node.getNode(_loc13_,_loc14_);
            _loc11_.module = _loc10_;
            if(!_loc2_ && _loc10_.type <= 3)
            {
               cabin = _loc10_;
               _loc2_ = _loc11_;
               _loc11_.linked = true;
            }
            else
            {
               _loc5_.push(_loc11_);
            }
         }
         if(!_loc2_)
         {
            return;
         }
         while(_loc5_.length > 0)
         {
            Node.unflagAll();
            _loc2_.findLinked();
            _loc9_ = _loc5_.length - 1;
            while(_loc9_ >= 0)
            {
               _loc11_ = _loc5_[_loc9_];
               if(_loc11_.linked)
               {
                  _loc5_.splice(_loc9_,1);
               }
               else
               {
                  _loc11_.distance = Math.abs(_loc11_.X - _loc2_.X) + Math.abs(_loc11_.Y - _loc2_.Y);
               }
               _loc9_--;
            }
            if(_loc5_.length > 0)
            {
               _loc5_.sortOn("distance",16);
               _loc11_ = _loc5_.shift();
               _loc11_.linkToClosest();
            }
         }
         _loc13_ = 0;
         while(_loc13_ < 9)
         {
            _loc14_ = 0;
            while(_loc14_ < 5)
            {
               _loc11_ = Node.getNode(_loc13_,_loc14_);
               if(_loc11_.down && _loc11_.down.module)
               {
                  if(_loc11_.left && _loc11_.left.module && (!_loc11_.right || !_loc11_.right.module))
                  {
                     _loc11_.linked = true;
                  }
                  else if(_loc11_.right && _loc11_.right.module && (!_loc11_.left || !_loc11_.left.module))
                  {
                     _loc11_.linked = true;
                  }
               }
               _loc14_++;
            }
            _loc13_++;
         }
         _loc13_ = 0;
         while(_loc13_ < 9)
         {
            _loc14_ = 0;
            while(_loc14_ < 5)
            {
               _loc11_ = Node.getNode(_loc13_,_loc14_);
               if(_loc11_.linked && !_loc11_.module)
               {
                  _loc6_ = _loc11_.neibCode();
                  if(_loc6_ > 2 && _loc6_ != 4 && _loc6_ != 8)
                  {
                     _loc4_ = Lib.loadObject("shipLink") as MSprite;
                     if(_loc6_ == 9 && (_loc11_.right.module && _loc11_.down.module))
                     {
                        _loc4_.frame = 5;
                     }
                     else if(_loc6_ == 12 && (_loc11_.left.module && _loc11_.down.module))
                     {
                        _loc4_.frame = 1;
                     }
                     else
                     {
                        _loc4_.frame = _loc6_ - 3;
                     }
                     links.addChild(_loc4_);
                     _loc4_.x = _loc13_ * 50;
                     _loc4_.y = _loc14_ * 50;
                  }
               }
               _loc14_++;
            }
            _loc13_++;
         }
         engines.length = 0;
         var _loc12_:Array = [];
         for each(_loc11_ in Node.all)
         {
            if(_loc11_.module)
            {
               if(!_loc11_.down || !_loc11_.down.linked)
               {
                  _loc12_.push(_loc11_.module);
               }
            }
         }
         _loc12_.sortOn(["x"],16);
         addEngines(_loc12_,0,param1.length);
         var _loc3_:Array = [];
         var _loc15_:Array = [];
         for each(_loc11_ in Node.all)
         {
            if(_loc11_.module)
            {
               if(!_loc11_.right || !_loc11_.right.linked)
               {
                  _loc11_.distance = _loc11_.X * 1000 + _loc11_.Y;
                  _loc15_.push(_loc11_);
               }
               if(!_loc11_.left || !_loc11_.left.linked)
               {
                  _loc11_.distanceL = _loc11_.X * -1000 + _loc11_.Y;
                  _loc3_.push(_loc11_);
               }
            }
         }
         _loc3_.sortOn(["distanceL"],16);
         _loc15_.sortOn(["distance"],16);
         _loc11_ = _loc3_.pop();
         addWing(_loc11_,-1);
         _loc11_ = _loc15_.pop();
         addWing(_loc11_,1);
      }
      
      private function addWing(param1:Node, param2:Number) : void
      {
         var _loc3_:MSprite = null;
         if(param1)
         {
            _loc3_ = Lib.loadObject("shipLink") as MSprite;
            _loc3_.x = 0;
            _loc3_.y = 35 * param2;
            _loc3_.scaleY = param2;
            _loc3_.frame = 13;
            param1.module.addChild(_loc3_);
            onModuleLinks.push(_loc3_);
         }
      }
      
      private function addEngines(param1:Array, param2:Number, param3:int) : void
      {
         if(param1.length == 1)
         {
            addEngine(param1[0],param2);
         }
         else
         {
            addEngine(param1.pop(),param2);
            addEngine(param1.shift(),param2);
         }
      }
      
      private function addEngine(param1:Module, param2:Number) : void
      {
         var _loc3_:MSprite = null;
         if(param1)
         {
            _loc3_ = Lib.loadObject("engine") as MSprite;
            _loc3_.r = param2;
            _loc3_.x = 0;
            _loc3_.y = 0;
            engines.push(_loc3_.getChildrenByName("f"));
            param1.addChildAt(_loc3_,0);
         }
      }
      
      public function save(param1:Array) : void
      {
         var _loc2_:Array = [];
         for each(var _loc3_:Module in param1)
         {
            _loc2_.push(_loc3_.save(x_Global,y_Global));
         }
         Settings.write("SHIP",_loc2_.join("#"));
      }
      
      public function sortModulesByGunLen(param1:Array) : void
      {
         for each(var _loc2_:Module in param1)
         {
            _loc2_.priority = 0;
            if(_loc2_.gun)
            {
               _loc2_.priority = _loc2_.gun.shootPoint * 1000 + _loc2_.y;
            }
            else if(_loc2_.type == 25)
            {
               _loc2_.priority = 100000000;
            }
         }
         param1.sortOn("priority",16);
      }
      
      public function loadModules() : Array
      {
         var _loc3_:Array = null;
         var _loc1_:Array = [];
         var _loc2_:String = Settings.read("SHIP","");
         if(_loc2_)
         {
            _loc3_ = _loc2_.split("#");
            while(_loc3_.length > 0)
            {
               _loc1_.push(Module.load(_loc3_.pop()));
            }
         }
         return _loc1_;
      }
      
      public function load() : void
      {
         var _loc2_:Module = null;
         disposeModules();
         var _loc1_:Array = loadModules();
         while(_loc1_.length > 0)
         {
            _loc2_ = _loc1_.pop();
            _loc2_.isOnShipModule = true;
            modules.addChild(_loc2_);
         }
         rebuildLinks();
      }
      
      public function disableEngines() : void
      {
         for each(var _loc1_:MSprite in engines)
         {
            _loc1_.visible = false;
         }
         fuelIsGo = false;
      }
      
      public function enableEngines() : void
      {
         fuelIsGo = true;
         for each(var _loc1_:MSprite in engines)
         {
            _loc1_.visible = true;
         }
      }
      
      public function disposeModules() : void
      {
         while(modules.childrens.length > 0)
         {
            (modules.childrens[0] as MDisplayObject).remove();
         }
      }
      
      public function reset() : void
      {
         engines.length = 0;
         disposeLinks();
      }
      
      public function disposeLinks() : void
      {
         var _loc2_:MDisplayObject = null;
         var _loc1_:MSprite = null;
         while(onModuleLinks.length > 0)
         {
            _loc2_ = onModuleLinks.pop() as MDisplayObject;
            if(_loc2_.parent)
            {
               _loc2_.remove();
            }
         }
         while(links.childrens.length > 0)
         {
            (links.childrens[0] as MDisplayObject).remove();
         }
         while(engines.length > 0)
         {
            _loc1_ = engines.pop();
            _loc1_.parent.remove();
         }
      }
      
      public function normalize() : void
      {
         var _loc4_:int = 0;
         var _loc7_:MDisplayObject = null;
         fuelAlertShowed = false;
         var _loc3_:Number = 100000;
         var _loc2_:Number = -100000;
         var _loc5_:Number = 1000000;
         var _loc1_:Number = -100000;
         for each(var _loc6_:Module in modules.childrens)
         {
            _loc4_ = _loc6_.childrens.length - 1;
            while(_loc4_ >= 0)
            {
               _loc7_ = _loc6_.childrens[_loc4_];
               if(_loc7_ is Gun || _loc7_ is Taker)
               {
                  if(_loc7_ == _loc6_.gun)
                  {
                     guns.addChild(_loc7_);
                     _loc6_.gun = _loc7_ as Gun;
                  }
                  else
                  {
                     guns.addChild(_loc7_);
                  }
                  _loc7_.r += _loc6_.r;
                  _loc7_.x += _loc6_.x;
                  _loc7_.y += _loc6_.y;
               }
               _loc4_--;
            }
            if(_loc6_.y > _loc2_)
            {
               _loc2_ = _loc6_.y;
            }
            if(_loc6_.y < _loc3_)
            {
               _loc3_ = _loc6_.y;
            }
            if(_loc6_.x < _loc5_)
            {
               _loc5_ = _loc6_.x;
            }
            if(_loc6_.x > _loc1_)
            {
               _loc1_ = _loc6_.x;
            }
         }
         modules.x = int((_loc1_ + _loc5_) / -2);
         modules.y = int((_loc2_ + _loc3_) / -2);
         links.x = modules.x;
         links.y = modules.y;
         guns.x = modules.x;
         guns.y = modules.y;
         height = (_loc2_ - _loc3_) / 2 + 25;
         width = (_loc1_ - _loc5_) / 2 + 25;
         currentFuel = TOTAL_FUEL;
      }
      
      private function getClosestModule(param1:Number, param2:Number) : Module
      {
         var _loc3_:Module = null;
         var _loc4_:int = 0;
         var _loc5_:int = 0;
         var _loc6_:int = 10000000;
         for each(var _loc7_:Module in modules.childrens)
         {
            _loc4_ = param1 - _loc7_.x;
            _loc5_ = param2 - _loc7_.y;
            _loc4_ = _loc4_ * _loc4_ + _loc5_ * _loc5_;
            if(_loc4_ < _loc6_)
            {
               _loc6_ = _loc4_;
               _loc3_ = _loc7_;
            }
         }
         return _loc3_;
      }
      
      override public function constructor() : void
      {
         onModuleLinks.length = 0;
      }
      
      override public function destructor() : void
      {
         engines.length = 0;
      }
      
      override public function update() : void
      {
         if(!Module.dragTime)
         {
            var _loc1_:GameplayScene = GameplayScene;
            if(!gameObjects.scenes.GameplayScene._gameIsEnded)
            {
               if(!fuelAlertShowed && currentFuel <= 0)
               {
                  GameplayScene.currentScene.descFrame.show(MLocale.g("MECHANIC"),MLocale.g("MECHANIC_F"));
                  Sounder.snd(25);
                  fuelAlertShowed = true;
               }
               disableEngines();
               if(currentFuel > 0)
               {
                  if(Keys.is_down)
                  {
                     enableEngines();
                     ySpeed += SPEED;
                  }
                  if(Keys.is_up)
                  {
                     ySpeed -= SPEED;
                     enableEngines();
                  }
                  if(Keys.is_right)
                  {
                     rSpeed += (0.06 - r) / 1000;
                     enableEngines();
                     xSpeed += SPEED;
                  }
                  if(Keys.is_left)
                  {
                     rSpeed += (-0.06 - r) / 1000;
                     enableEngines();
                     xSpeed -= SPEED;
                  }
                  if(currentFuel > 0)
                  {
                     if(fuelIsGo)
                     {
                        if(GameplayScene.lockScreenCounter <= 0)
                        {
                           currentFuel -= 0.005;
                        }
                     }
                     currentFuel -= 0.0015;
                     if(currentFuel < 1)
                     {
                        if(Math.random() > currentFuel)
                        {
                           disableEngines();
                        }
                     }
                  }
                  xSpeed *= 0.99;
                  ySpeed *= 0.99;
               }
               else
               {
                  xSpeed *= 0.995;
                  ySpeed *= 0.995;
               }
               if(GameplayScene.lockScreenCounter > 0)
               {
                  xSpeed *= 0.98;
                  ySpeed *= 0.98;
               }
               rSpeed *= 0.95;
               x += xSpeed;
               y += ySpeed;
               r += rSpeed;
            }
            else
            {
               x += xSpeed;
               y += ySpeed;
               r += rSpeed;
               xSpeed *= 0.995;
               ySpeed *= 0.995;
               rSpeed *= 0.95;
            }
         }
      }
   }
}

