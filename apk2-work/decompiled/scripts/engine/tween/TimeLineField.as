package engine.tween
{
   import engine.MMovieClip;
   import engine.system.call;
   import engine.uk.co.bigroom.utils.ObjectPool;
   
   public class TimeLineField
   {
      
      public var nextSwitchTime:int;
      
      public var currentTime:int;
      
      public var loopFrameNum:int;
      
      public var currentFrameNum:int;
      
      public var currentFrame:TimelineKeyframe;
      
      public var speedDivider:Number;
      
      public var currentValue:Number;
      
      public var targetValue:Number;
      
      public var speed:Number;
      
      public var setter:Function;
      
      public var target:MMovieClip;
      
      public var type:int;
      
      public var fieldName:String;
      
      public var frames:Array = [];
      
      public function TimeLineField()
      {
         super();
      }
      
      public function reset(param1:MMovieClip) : void
      {
         target = param1;
         currentTime = 0;
         nextSwitchTime = 0;
         currentFrameNum = 0;
         currentFrame = frames[0];
         currentValue = currentFrame.value;
         targetValue = currentValue;
         speed = 0;
         switch(fieldName)
         {
            case "x":
               setter = target.setX;
               break;
            case "y":
               setter = target.setY;
               break;
            case "r":
               setter = target.setR;
               break;
            case "alpha":
               setter = target.setA;
               break;
            case "scale":
               setter = target.setScale;
               break;
            case "tintR":
               setter = target.setTintR;
               break;
            case "tintG":
               setter = target.setTintG;
               break;
            case "tintB":
               setter = target.setTintB;
               break;
            case "xSpeed":
               setter = target.setxSpeed;
               break;
            case "ySpeed":
               setter = target.setySpeed;
               break;
            case "rSpeed":
               setter = target.setrSpeed;
               break;
            case "animation":
               setter = target.setanimation;
               break;
            case "frame":
               setter = target.setframe;
               break;
            case "animSpeed":
               setter = target.setanimSpeed;
               break;
            case "visible":
               setter = target.setvisible;
               break;
            case "scaleX":
               setter = target.setscaleX;
               break;
            case "scaleY":
               setter = target.setscaleY;
               break;
            default:
               setter = null;
         }
         if(setter != null)
         {
            setter(currentValue);
         }
         else
         {
            target[fieldName] = currentValue;
         }
      }
      
      public function update() : void
      {
         var _loc1_:Number = NaN;
         if(nextSwitchTime === currentTime)
         {
            if(currentFrame.call)
            {
               call(currentFrame.call,target);
            }
            if(type != 0)
            {
               if(setter != null)
               {
                  setter(currentFrame.value);
               }
               else
               {
                  target[fieldName] = currentFrame.value;
               }
            }
            currentFrameNum = currentFrameNum + 1;
            if(currentFrameNum >= frames.length)
            {
               currentFrameNum = loopFrameNum;
               currentTime = (frames[currentFrameNum] as TimelineKeyframe).time - 1;
            }
            currentFrame = frames[currentFrameNum];
            nextSwitchTime = currentFrame.time;
            if(type === 0)
            {
               targetValue = currentFrame.value;
               _loc1_ = nextSwitchTime - currentTime;
               if(_loc1_ < 1)
               {
                  _loc1_ = 1;
               }
               if(currentFrame.smooth != 0)
               {
                  speed = (currentFrame.value - currentValue) / _loc1_;
               }
               speedDivider = _loc1_;
            }
         }
         if(type === 0)
         {
            if(currentFrame.smooth != 2)
            {
               speed += (targetValue - currentValue) / speedDivider;
               speed *= 0.85;
            }
            currentValue += speed;
            if(setter != null)
            {
               setter(currentValue);
            }
            else
            {
               target[fieldName] = currentValue;
            }
         }
         currentTime = currentTime + 1;
      }
      
      public function getValue(param1:int) : *
      {
         var _loc5_:TimelineKeyframe = frames[0];
         var _loc4_:int = 0;
         while(_loc4_ < frames.length && (frames[_loc4_] as TimelineKeyframe).time < param1)
         {
            _loc5_ = frames[_loc4_];
            _loc4_++;
         }
         if(_loc4_ >= frames.length)
         {
            return _loc5_.value;
         }
         if(type != 0)
         {
            return _loc5_.value;
         }
         var _loc3_:TimelineKeyframe = frames[_loc4_] as TimelineKeyframe;
         if(_loc3_ === _loc5_)
         {
            return _loc3_.value;
         }
         var _loc2_:Number = (param1 - _loc5_.time) / (_loc3_.time - _loc5_.time);
         return _loc3_.value * _loc2_ + _loc5_.value * (1 - _loc2_);
      }
      
      public function clone() : TimeLineField
      {
         var _loc1_:TimeLineField = ObjectPool.getObject(TimeLineField);
         _loc1_.fieldName = fieldName;
         _loc1_.type = type;
         _loc1_.loopFrameNum = loopFrameNum;
         for each(var _loc2_:TimelineKeyframe in frames)
         {
            _loc1_.frames.push(_loc2_.clone());
         }
         return _loc1_;
      }
      
      public function dispose() : void
      {
         while(frames.length > 0)
         {
            ObjectPool.disposeObject(frames.pop(),TimelineKeyframe);
         }
         ObjectPool.disposeObject(this,TimeLineField);
      }
   }
}

