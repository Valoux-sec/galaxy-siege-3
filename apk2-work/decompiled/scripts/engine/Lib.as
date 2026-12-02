package engine
{
   import avmplus.getQualifiedClassName;
   import engine.reest.GreestRecord;
   import engine.reest.Reests;
   import engine.system.ReflectionRecord;
   import engine.system.StringBuilder;
   import engine.uk.co.bigroom.utils.ObjectPool;
   import flash.geom.Rectangle;
   import flash.utils.Dictionary;
   
   public class Lib
   {
      
      public static var needInit:Boolean = true;
      
      public static var staticScenes:Array = [];
      
      public static var scenes:Array = [];
      
      public static var objects:Array = [];
      
      private static var reflections:Dictionary = new Dictionary();
      
      private static var innerConstructors:Array = [];
      
      public function Lib()
      {
         super();
      }
      
      public static function disposeObjectAndChildrens(param1:MDisplayObject) : void
      {
         if(param1)
         {
            if(param1 is MScene)
            {
               if((param1 as MScene).isStatic)
               {
                  return;
               }
            }
            param1.destructor();
            param1.removeAllChilds();
            if(param1.parent)
            {
               param1.detachFromParent();
            }
            disposeObjectProtected(param1);
         }
      }
      
      public static function clear() : void
      {
         scenes.length = 0;
         objects.length = 0;
      }
      
      public static function clearStaticScenes() : void
      {
         var _loc1_:MScene = null;
         for(var _loc2_:String in staticScenes)
         {
            _loc1_ = staticScenes[_loc2_];
            _loc1_.isStatic = false;
            disposeObjectAndChildrens(_loc1_);
            delete staticScenes[_loc2_];
         }
      }
      
      public static function disposeObjectProtected(param1:MDisplayObject) : void
      {
         ObjectPool.disposeObject(param1);
      }
      
      public static function reflectionsFromXML(param1:XML) : void
      {
         var _loc2_:ReflectionRecord = null;
         var _loc7_:int = 0;
         var _loc8_:XMLList = null;
         var _loc6_:String = null;
         var _loc5_:XMLList = param1.elements("class");
         for each(var _loc3_:XML in _loc5_)
         {
            _loc2_ = new ReflectionRecord();
            _loc7_ = int(_loc3_.@id);
            _loc8_ = _loc3_.elements("field");
            for each(var _loc4_:XML in _loc8_)
            {
               _loc6_ = _loc4_.@name;
               _loc2_.fields[_loc6_] = parseInt(_loc4_.@type);
            }
            _loc2_.classID = _loc3_.@id;
            reflections[_loc7_] = _loc2_;
         }
      }
      
      public static function fromXML(param1:XML, param2:XML) : void
      {
         if(!needInit)
         {
            return;
         }
         scenes = arrayLibFromXML(param1);
         objects = arrayLibFromXML(param2);
         needInit = false;
      }
      
      public static function toObjectsXML() : StringBuilder
      {
         return libArraryToXML(objects,"objects");
      }
      
      public static function toScenesXML() : StringBuilder
      {
         return libArraryToXML(scenes,"scenes");
      }
      
      public static function arrayLibFromXML(param1:XML) : Array
      {
         var _loc4_:String = null;
         var _loc3_:Array = [];
         var _loc2_:XMLList = param1.elements();
         for each(var _loc5_:XML in _loc2_)
         {
            _loc4_ = _loc5_.@ueuaaie;
            _loc3_[_loc4_] = arrayObjFromXML(_loc5_);
         }
         return _loc3_;
      }
      
      private static function libArraryToXML(param1:Array, param2:String) : StringBuilder
      {
         var _loc4_:StringBuilder = new StringBuilder();
         _loc4_.append("<" + param2 + ">");
         for(var _loc3_:String in param1)
         {
            objectArrayToXML(param1[_loc3_],_loc3_,_loc4_);
         }
         _loc4_.append("</" + param2 + ">");
         return _loc4_;
      }
      
      public static function parseVal(param1:int, param2:String) : *
      {
         var _loc3_:Array = null;
         switch(param1)
         {
            case 0:
            case 1:
            case 5:
            case 8:
               if(param2.length > 0)
               {
                  return parseFloat(param2);
               }
               return 0;
            case 2:
               if(param2 != "")
               {
                  _loc3_ = param2.split("d");
                  return new Rectangle(parseFloat(_loc3_[0]),parseFloat(_loc3_[1]),parseFloat(_loc3_[2]),parseFloat(_loc3_[3]));
               }
               return new Rectangle();
            case 3:
            case 6:
            case 7:
            case 9:
               return param2;
            case 4:
               if(param2 === "true")
               {
                  return true;
               }
               return false;
            default:
               return;
         }
      }
      
      public static function arrayObjFromXML(param1:XML) : Array
      {
         var _loc8_:int = 0;
         var _loc2_:String = null;
         var _loc11_:Array = null;
         var _loc3_:Array = [];
         var _loc4_:ReflectionRecord = Lib.getReflectionByID(parseInt(param1.@classID));
         if(!_loc4_)
         {
            _loc4_ = Lib.getReflectionByID(3);
         }
         _loc3_[":c"] = Reests.oreest.getItemByID(_loc4_.classID).c;
         for(var _loc10_:String in _loc4_.fields)
         {
            try
            {
               _loc8_ = int(_loc4_.fields[_loc10_]);
               _loc2_ = param1.attribute(_loc10_);
               _loc3_[_loc10_] = parseVal(_loc8_,_loc2_);
            }
            catch(e:Error)
            {
            }
         }
         var _loc7_:String = param1.@tl;
         if(_loc7_)
         {
            _loc3_[":t"] = MMovieClip.lineFromXML({"t":_loc7_});
         }
         var _loc5_:String = param1.@tm;
         if(_loc5_)
         {
            _loc3_[":g"] = MTileGrid.mapFromXML({"t":_loc5_});
         }
         var _loc9_:XMLList = param1.elements("node");
         if(_loc9_.length() > 0)
         {
            _loc11_ = [];
            _loc3_[":h"] = _loc11_;
         }
         for each(var _loc6_:XML in _loc9_)
         {
            _loc11_.push(arrayObjFromXML(_loc6_));
         }
         return _loc3_;
      }
      
      private static function objectArrayToXML(param1:Array, param2:String, param3:StringBuilder) : void
      {
         var _loc7_:* = undefined;
         var _loc4_:Rectangle = null;
         var _loc9_:Array = param1[":h"];
         var _loc6_:int = Reests.oreest.getIdByClass(param1[":c"]);
         var _loc8_:Array = param1[":t"];
         var _loc10_:Vector.<Vector.<int>> = param1[":g"];
         param3.append("<node ");
         if(param2)
         {
            param3.append("ueuaaie=\"" + param2 + "\" ");
         }
         param3.append("classID=\"" + _loc6_ + "\" ");
         for(var _loc11_:String in param1)
         {
            if(_loc11_.charCodeAt(0) != 58)
            {
               _loc7_ = param1[_loc11_];
               if(_loc7_ is Rectangle)
               {
                  _loc4_ = _loc7_ as Rectangle;
                  if(_loc4_.x != 0 || _loc4_.y != 0 || _loc4_.width != 0 || _loc4_.height != 0)
                  {
                     param3.append(_loc11_ + "=\"" + _loc4_.x.toString() + "d" + _loc4_.y.toString() + "d" + _loc4_.width.toString() + "d" + _loc4_.height.toString() + "\" ");
                  }
               }
               else if(_loc7_)
               {
                  param3.append(_loc11_ + "=\"" + _loc7_ + "\" ");
               }
            }
         }
         if(_loc8_)
         {
            param3.append("tl=\"" + MMovieClip.timelineToXML(_loc8_) + "\" ");
         }
         else if(_loc10_)
         {
            param3.append("tm=\"" + MTileGrid.mapToXML(_loc10_) + "\" ");
         }
         param3.append(">");
         for each(var _loc5_:Array in _loc9_)
         {
            objectArrayToXML(_loc5_,null,param3);
         }
         param3.append("</node>");
      }
      
      public static function hasObject(param1:String) : Boolean
      {
         return objects[param1] != null;
      }
      
      public static function getObjectsList(param1:String) : Array
      {
         var _loc2_:Array = [];
         for(var _loc3_:String in objects)
         {
            if(_loc3_.lastIndexOf(param1) === 0)
            {
               _loc2_.push(_loc3_);
            }
         }
         return _loc2_;
      }
      
      public static function hasScene(param1:String) : Boolean
      {
         return scenes[param1] != null;
      }
      
      public static function loadObject(param1:String) : *
      {
         var _loc5_:MDisplayObject = null;
         var _loc3_:GreestRecord = null;
         var _loc4_:MSprite = null;
         var _loc2_:Array = objects[param1];
         if(_loc2_)
         {
            _loc5_ = arrayToObj(_loc2_);
         }
         else
         {
            try
            {
               _loc3_ = Reests.oreest.getItemByClassName(param1);
            }
            catch(e:Error)
            {
               throw new Error("Library no contain object: \"" + param1 + "\"");
            }
            if(_loc3_)
            {
               _loc5_ = ObjectPool.getObject(_loc3_.c);
               _loc5_.newPreConstruction();
               _loc5_.name = "";
            }
            else
            {
               _loc4_ = ObjectPool.getObject(MSprite);
               _loc4_.newPreConstruction();
               _loc4_.name = "invalid name object";
               _loc4_.animation = 1 + Math.random() * 10;
               _loc5_ = _loc4_;
            }
         }
         _loc5_.constructorInner();
         return _loc5_;
      }
      
      public static function clone(param1:MDisplayObject) : MDisplayObject
      {
         var _loc2_:MDisplayObject = null;
         Lib.saveObject(param1,"EDITOR:clone");
         _loc2_ = Lib.loadObject("EDITOR:clone");
         Lib.deleteObject("EDITOR:clone");
         _loc2_.x = param1.x;
         _loc2_.y = param1.y;
         return _loc2_;
      }
      
      public static function saveObject(param1:MDisplayObject, param2:String) : void
      {
         objects[param2] = objToArray(param1);
      }
      
      public static function saveScene(param1:MScene, param2:String) : void
      {
         scenes[param2] = objToArray(param1);
      }
      
      public static function changeSceneClass(param1:String, param2:String) : void
      {
         scenes[param1][":c"] = Reests.oreest.getItemByClassName(param2).c;
      }
      
      public static function changeObjectClass(param1:String, param2:String) : void
      {
         objects[param1][":c"] = Reests.oreest.getItemByClassName(param2).c;
      }
      
      private static function objToArray(param1:MDisplayObject) : Array
      {
         var _loc5_:* = undefined;
         var _loc7_:Array = null;
         var _loc4_:MDisplayObjectContainer = null;
         var _loc2_:Array = [];
         var _loc3_:ReflectionRecord = getReflection(param1);
         _loc2_[":c"] = Reests.oreest.getItemByID(_loc3_.classID).c;
         for(var _loc6_:String in _loc3_.fields)
         {
            _loc5_ = param1[_loc6_];
            if(_loc5_ is Rectangle)
            {
               _loc2_[_loc6_] = (_loc5_ as Rectangle).clone();
            }
            else
            {
               _loc2_[_loc6_] = _loc5_;
            }
         }
         if(param1 is MMovieClip)
         {
            _loc2_[":t"] = (param1 as MMovieClip).cloneTimeLine();
         }
         else if(param1 is MTileGrid)
         {
            _loc2_[":g"] = MTileGrid.cloneMap((param1 as MTileGrid).map);
         }
         if(param1 is MDisplayObjectContainer)
         {
            _loc7_ = [];
            _loc2_[":h"] = _loc7_;
            _loc4_ = param1 as MDisplayObjectContainer;
            for each(var _loc8_:MDisplayObject in _loc4_.childrens)
            {
               _loc7_.push(objToArray(_loc8_));
            }
         }
         return _loc2_;
      }
      
      public static function getClassName(param1:MDisplayObject) : String
      {
         return getQualifiedClassName(param1).replace("::",".");
      }
      
      public static function getReflection(param1:MDisplayObject) : ReflectionRecord
      {
         return reflections[Reests.oreest.getIdByClassName(getClassName(param1))];
      }
      
      public static function getReflectionByID(param1:int) : ReflectionRecord
      {
         return reflections[param1];
      }
      
      public static function getReflectionByClassName(param1:String) : ReflectionRecord
      {
         try
         {
            return reflections[Reests.oreest.getIdByClassName(param1)];
         }
         catch(e:Error)
         {
         }
         return null;
      }
      
      private static function arrayToObj(param1:Array) : MDisplayObject
      {
         var _loc4_:* = undefined;
         var _loc2_:MDisplayObject = null;
         var _loc7_:Array = null;
         var _loc3_:MDisplayObjectContainer = null;
         var _loc5_:MDisplayObject = null;
         var _loc8_:MDisplayObject = ObjectPool.getObject(param1[":c"]);
         _loc8_.newPreConstruction();
         for(var _loc6_:String in param1)
         {
            if(_loc6_.charCodeAt(0) != 58)
            {
               try
               {
                  _loc4_ = param1[_loc6_];
                  if(_loc4_ is Rectangle)
                  {
                     _loc8_[_loc6_] = (_loc4_ as Rectangle).clone();
                  }
                  else
                  {
                     _loc8_[_loc6_] = _loc4_;
                  }
               }
               catch(e:Error)
               {
                  trace("field acess error: " + _loc6_);
                  continue;
               }
            }
         }
         if(_loc8_ is MReference)
         {
            _loc2_ = loadObject((_loc8_ as MReference).libReference);
            _loc2_.x = _loc8_.x;
            _loc2_.y = _loc8_.y;
            _loc2_.r = _loc8_.r;
            _loc2_.scale = _loc8_.scale;
            _loc2_.name = _loc8_.name;
            disposeObjectAndChildrens(_loc8_);
            if((_loc8_ as MReference).noContainer)
            {
               innerConstructors.push((_loc2_ as MDisplayObjectContainer).giveAllChildsToParent);
            }
            _loc8_ = _loc2_;
         }
         if(_loc8_ is MMovieClip)
         {
            (_loc8_ as MMovieClip).setTimeLine(param1[":t"]);
         }
         else if(_loc8_ is MTileGrid)
         {
            (_loc8_ as MTileGrid).setMap(param1[":g"]);
         }
         if(_loc8_ is MDisplayObjectContainer)
         {
            _loc7_ = param1[":h"];
            _loc3_ = _loc8_ as MDisplayObjectContainer;
            for each(var _loc9_:Array in _loc7_)
            {
               _loc5_ = arrayToObj(_loc9_);
               _loc3_.addChild(_loc5_);
               _loc5_.linkNameToParent();
            }
         }
         return _loc8_;
      }
      
      public static function loadScene(param1:String) : MScene
      {
         var _loc3_:MScene = null;
         var _loc2_:Array = null;
         if(staticScenes[param1])
         {
            return staticScenes[param1];
         }
         _loc2_ = scenes[param1];
         if(_loc2_)
         {
            _loc3_ = arrayToObj(_loc2_) as MScene;
         }
         if(!_loc2_ || !_loc3_)
         {
            _loc3_ = ObjectPool.getObject(MScene);
            _loc3_.name = "scene template";
            _loc3_.isStatic = false;
            _loc3_.isNoStackable = false;
         }
         if(param1.indexOf(":") < 0)
         {
            _loc3_.nameInLib = param1;
         }
         if(_loc3_.isStatic && _loc3_.nameInLib.indexOf(":") < 0)
         {
            staticScenes[_loc3_.nameInLib] = _loc3_;
         }
         while(innerConstructors.length > 0)
         {
            (innerConstructors.pop() as Function)();
         }
         _loc3_.constructorInner();
         return _loc3_;
      }
      
      public static function deleteScene(param1:String) : void
      {
         delete scenes[param1];
      }
      
      public static function deleteObject(param1:String) : void
      {
         delete objects[param1];
      }
   }
}

